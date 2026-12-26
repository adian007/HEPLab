//! Silicon absorber experiments. Depth along x; transverse opening schematic.
use crate::{
    random::{uniform, Address},
    require, Result,
};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};

const X0: f64 = 0.09370;
const LAMBDA: f64 = 0.4652;
const EC: f64 = 0.04019;

pub fn simulate(mode: u32, energy: u32, depth_cm: u32, seed: u32) -> Result<Value> {
    require(
        mode <= 2 && (1..=10).contains(&energy) && (5..=150).contains(&depth_cm),
        "outside absorber range",
    )?;
    let length = depth_cm as f64 * 0.01;
    let nuclear = mode == 2;
    let model = if nuclear {
        "silicon-first-inelastic-v1"
    } else {
        "silicon-heitler-v1"
    };
    let config =
        json!({"model":model,"mode":mode,"energy_gev":energy,"depth_cm":depth_cm,"seed":seed});
    let mut out = json!({"config":config,"provenance":{"version":1,"model":model,"backend":"rust-native","validation":"unvalidated","seed":seed,
 "config_sha256":format!("{:x}",Sha256::digest(config.to_string())),
 "units":{"position":"m","energy":"GeV"},"numerical_settings":{"x0_m":X0,"lambda_m":LAMBDA,"critical_gev":EC},
 "sources":["https://pdg.lbl.gov/2024/AtomicNuclearProperties/HTML/silicon_Si.html"],
 "limitations":["Educational. Schematic transverse opening. Equal energy splitting. Nuclear transport ends at first interaction."]}});
    let mut rng = Address {
        master_seed: seed.into(),
        event_key: "absorber".into(),
        object_id: 0,
        stage_id: "depth".into(),
        counter: 0,
        correlation_group: "single".into(),
        model_id: model.into(),
    };
    let mut lines = vec![];
    if nuclear {
        let mut count = 0;
        for i in 0..100 {
            rng.object_id = i;
            let x = -LAMBDA * uniform(&rng)?.ln();
            let y = (i % 10) as f64 * 0.012 - 0.054;
            let z = (i / 10) as f64 * 0.012 - 0.054;
            if x <= length {
                count += 1;
            }
            lines.push(json!([[0., y, z], [x.min(length), y, z], "p", x <= length]));
        }
        out["interactions"] = json!(count);
        out["probability"] = json!(-(-length / LAMBDA).exp_m1());
    } else {
        // Heitler binary splitting, one generation per radiation length.
        let mut queue = vec![(
            [0., 0., 0.],
            if mode == 0 { "e-" } else { "gamma" },
            energy as f64,
            0.,
            0.,
        )];
        let mut absorbed = 0.;
        let mut leakage = 0.;
        let mut conversions = 0;
        while let Some((start, kind, e, dy, dz)) = queue.pop() {
            let step = X0.min(length - start[0]);
            let end = [start[0] + step, start[1] + dy * step, start[2] + dz * step];
            let stop = e <= EC;
            lines.push(json!([start, end, kind, stop && step >= X0]));
            if step < X0 {
                leakage += e;
                continue;
            }
            if stop {
                absorbed += e;
                continue;
            }
            let children = if kind == "gamma" {
                conversions += 1;
                ["e-", "e+"]
            } else {
                [kind, "gamma"]
            };
            rng.object_id = lines.len() as u64;
            let angle = std::f64::consts::TAU * uniform(&rng)?;
            let spread = 0.008 / e;
            for (child, sign) in children.into_iter().zip([-1., 1.]) {
                queue.push((
                    end,
                    child,
                    e / 2.,
                    dy + sign * spread * angle.cos(),
                    dz + sign * spread * angle.sin(),
                ));
            }
        }
        out["absorbed_gev"] = json!(absorbed);
        out["leakage_gev"] = json!(leakage);
        out["conversions"] = json!(conversions);
    }
    out["segments"] = json!(lines);
    Ok(out)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn branches_and_budget() {
        for mode in 0..2 {
            for depth in [5, 60, 150] {
                let a = simulate(mode, 10, depth, 17).unwrap();
                assert_eq!(
                    a["absorbed_gev"].as_f64().unwrap() + a["leakage_gev"].as_f64().unwrap(),
                    10.
                );
                assert!(a["segments"].as_array().unwrap().len() <= 511);
                if depth == 150 {
                    assert!(a["conversions"].as_u64().unwrap() > 0);
                }
            }
        }
    }
    #[test]
    fn attenuation() {
        let mut total = 0;
        for seed in 0..50 {
            let a = simulate(2, 10, 47, seed).unwrap();
            total += a["interactions"].as_u64().unwrap();
            assert!(
                a["interactions"].as_u64()
                    <= simulate(2, 10, 100, seed).unwrap()["interactions"].as_u64()
            );
        }
        assert!((total as f64 / 5000. - (1. - (-0.47 / LAMBDA).exp())).abs() < 0.025);
        assert!(simulate(4, 0, 0, 0).is_err());
    }
}
