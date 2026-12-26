//! Thin surface approximation. First outward visit to each sensor only.
use crate::{
    field_lab::{tracker, Config},
    geometry::{intersect, Surface},
    material::{digitize, interact, Electronics, Slab},
    propagate_uniform_bz,
    random::Address,
    require, FourVector, PhysicsError, Result, TrackState,
};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};

// PDG 2024 Passage of particles through matter, Bethe mean collision loss.
// Parameters: https://pdg.lbl.gov/2024/AtomicNuclearProperties/MUE/muE_silicon_Si.txt
fn stopping(bg: f64, mass: f64) -> f64 {
    let x = bg.log10();
    let delta = if x < 0.2015 {
        0.14 * 10f64.powf(2. * (x - 0.2015))
    } else {
        2. * bg.ln() - 4.4355 + 0.1492 * (2.8716 - x).max(0.).powf(3.2546)
    };
    let b2 = bg * bg / (1. + bg * bg);
    let me = 0.51099895; // MeV
    let ratio = me / (mass * 1000.);
    let q = 2. * me * bg * bg;
    let tmax = q / (1. + 2. * bg.hypot(1.) * ratio + ratio * ratio);
    // MeV cm²/g to GeV/m
    0.307075 * 14. / 28.0855 / b2
        * (0.5 * (q * tmax / 0.000173_f64.powi(2)).ln() - b2 - delta / 2.)
        * 0.2329
}

// Moyal approximation to the asymmetric thin-layer loss core.
// -ln(Z^2), Z standard normal, has mean Euler gamma + ln(2).
fn moyal(z: f64) -> f64 {
    -2. * z.abs().max(f64::MIN_POSITIVE).ln() - 1.2703628454614782
}

pub fn run(
    c: Config,
    eta: f64,
    species: i32,
    um: u32,
    threshold: u32,
    seed: u32,
    scatter: bool,
) -> Result<Value> {
    simulate(c, eta, species, um, threshold, seed, scatter, false)
}

#[allow(clippy::too_many_arguments)]
pub fn simulate(
    c: Config,
    eta: f64,
    species: i32,
    um: u32,
    threshold: u32,
    seed: u32,
    scatter: bool,
    fluctuate: bool,
) -> Result<Value> {
    require(
        matches!(species, 13 | 211 | 2212),
        "Silicon mode supports muons, pions and protons.",
    )?;
    require(
        (100..=1000).contains(&um) && threshold <= 1000,
        "Invalid sensor settings",
    )?;
    let mut r = tracker(c, eta, species)?;
    let mass = crate::field_lab::particle_mass(species);
    let mut state = TrackState {
        position: [0.; 3],
        momentum: FourVector::from_pt_eta_phi_mass(c.pt_gev_c, eta, 0., mass)?,
        charge: c.charge_e.into(),
        time_ns: 0.,
    };
    let initial = state.momentum.energy;
    let mut segments = vec![state];
    let mut path = 0.;
    let mut hits = vec![];
    let mut loss = 0.;
    let mut accepted = 0;
    let electronics = Electronics {
        gain_adc_per_gev: 1e6,
        pedestal_adc: 0.,
        noise_sigma_adc: 4.,
        threshold_adc: threshold.into(),
        saturation_adc: 1023.,
    };
    for (index, radius) in [0.25, 0.5, 0.75, 1.].into_iter().enumerate() {
        if path >= c.path_m {
            break;
        }
        let cylinder = Surface::Cylinder {
            radius_m: radius,
            half_length_m: 2.,
        };
        let Some(&step) = intersect(state, &cylinder, c.bz_t, c.path_m - path)?.first() else {
            break;
        };
        path += step;
        state = propagate_uniform_bz(state, step, c.bz_t)?;
        let m = state.momentum;
        let cosine =
            (state.position[0] * m.px + state.position[1] * m.py) / (radius * m.momentum());
        require(
            cosine >= 0.12,
            "Grazing crossing. Reduce field or pseudorapidity.",
        )?;
        let address = Address {
            master_seed: seed.into(),
            event_key: "beam".into(),
            object_id: index as u64,
            stage_id: "sensor".into(),
            counter: 0,
            correlation_group: "nominal".into(),
            model_id: "silicon-v1".into(),
        };
        let mut slab = Slab {
            id: format!("Si{index}"),
            thickness_m: f64::from(um) * 1e-6 / cosine,
            radiation_length_m: 0.09370,
            stopping_power_gev_per_m: stopping(m.momentum() / mass, mass),
            min_beta_gamma: 0.2,
            max_beta_gamma: 100.,
            scatter,
        };
        let mean = slab.stopping_power_gev_per_m * slab.thickness_m;
        if fluctuate {
            let mut sample = address.clone();
            sample.stage_id = "moyal-loss".into();
            let beta = m.momentum() / m.energy;
            // Landau scale xi per metre of silicon in GeV/m.
            let scale = 0.307075 * 0.5 * 14. / 28.0855 * 0.2329 / (beta * beta);
            slab.stopping_power_gev_per_m += scale * moyal(crate::random::normal(&sample)?);
        }
        let change = interact(state, &slab, &address)?;
        // Collapse the slab to its centre. Keep the propagated crossing time and position.
        let outgoing: TrackState = serde_json::from_value(change["state"].clone())
            .map_err(|e| PhysicsError(e.to_string()))?;
        state.momentum = outgoing.momentum;
        segments.push(state);
        let deposit = slab.stopping_power_gev_per_m * slab.thickness_m;
        loss += deposit;
        let digit = digitize(deposit, &electronics, &address)?;
        if digit["accepted"] == true {
            accepted += 1;
        }
        hits.push(json!({"radius_m":radius,"position_m":state.position,"path_m":path,"time_ns":state.time_ns,
    "mean_kev":mean*1e6,"deposit_kev":deposit*1e6,"effective_um":slab.thickness_m*1e6,"theta0_rad":change["theta0_rad"],"digit":digit}));
    }
    let end = propagate_uniform_bz(state, (c.path_m - path).max(0.), c.bz_t)?;
    let mut points = Vec::new();
    let mut j = 0;
    for i in 0..=c.intervals {
        let t = end.time_ns * (i as f64 / c.intervals as f64);
        while j + 1 < segments.len() && segments[j + 1].time_ns <= t {
            j += 1;
        }
        let start = segments[j];
        let speed = start.momentum.momentum() / start.momentum.energy * 0.299792458;
        points.push(propagate_uniform_bz(start, (t - start.time_ns) * speed, c.bz_t)?.position);
    }
    let model = if fluctuate {
        "silicon-moyal-v1"
    } else {
        "silicon-barrel-v1"
    };
    let hash = Sha256::new()
        .chain_update(model)
        .chain_update(r["provenance"]["config_sha256"].as_str().unwrap())
        .chain_update(um.to_be_bytes())
        .chain_update(threshold.to_be_bytes())
        .chain_update(seed.to_be_bytes())
        .chain_update([scatter as u8])
        .finalize();
    r["config"]["model"] = json!(model);
    r["config"]["sensor"] = json!({"um":um,"threshold":threshold,"seed":seed,"scatter":scatter});
    if fluctuate {
        r["config"]["sensor"]["fluctuate"] = json!(true);
    }
    let p = &mut r["provenance"];
    p["model"] = json!(model);
    p["seed"] = json!(seed);
    p["config_sha256"] = json!(format!("{hash:x}"));
    p["validation"] = json!("unvalidated");
    p["sources"].as_array_mut().unwrap().push(json!(
        "https://pdg.lbl.gov/2024/AtomicNuclearProperties/MUE/muE_silicon_Si.txt"
    ));
    p["numerical_settings"]["electronics"] = json!(electronics);
    p["numerical_settings"]["sampling"] = json!("equal time, thin surfaces");
    p["units"]["deposit"] = json!("keV");
    p["limitations"]=json!(["First outward crossings only. Mean Bethe collision loss, Gaussian Highland core. No straggling, secondaries, decays or nuclear interactions. Illustrative electronics."]);
    if fluctuate {
        p["limitations"]=json!(["Mean-centred Moyal approximation. No hard delta rays, secondary transport or nuclear reactions in thin layers. First passes only."]);
    }
    r.as_object_mut()
        .unwrap()
        .remove("max_momentum_drift_gev_c");
    r["points_m"] = json!(points);
    r["flight_ns"] = json!(end.time_ns);
    // Fixed event and same analog samples at every discriminator setting.
    let scan: Vec<_> = [0, 50, 100, 125, 150, 200, 400, 800, 1000]
        .into_iter()
        .map(|level| {
            let count = hits
                .iter()
                .filter(|h| {
                    h["digit"]["analog_adc"]
                        .as_f64()
                        .is_some_and(|v| v >= level as f64)
                })
                .count();
            json!({"threshold":level, "accepted":count})
        })
        .collect();
    r["scan"] = json!(scan);
    r["hits"] = json!(hits);
    r["accepted"] = json!(accepted);
    r["loss_kev"] = json!(loss * 1e6);
    r["exit_energy_gev"] = json!(end.momentum.energy);
    r["energy_residual_gev"] = json!(initial - end.momentum.energy - loss);
    Ok(r)
}

#[cfg(test)]
mod tests {
    use super::*;
    const C: Config = Config {
        pt_gev_c: 1.,
        charge_e: -1,
        bz_t: 2.,
        path_m: 4.,
        intervals: 512,
    };
    #[test]
    fn fluctuations() {
        let a = simulate(C, 0.5, 13, 300, 40, 42, true, true).unwrap();
        assert_eq!(a, simulate(C, 0.5, 13, 300, 40, 42, true, true).unwrap());
        assert_ne!(
            a["loss_kev"],
            simulate(C, 0.5, 13, 300, 40, 43, true, true).unwrap()["loss_kev"]
        );
        assert!(a["energy_residual_gev"].as_f64().unwrap().abs() < 1e-12);
        let mut sum = 0.;
        for i in 0..2000 {
            let rng = Address {
                master_seed: i,
                event_key: "test".into(),
                object_id: 0,
                stage_id: "loss".into(),
                counter: 0,
                correlation_group: "a".into(),
                model_id: "moyal".into(),
            };
            sum += moyal(crate::random::normal(&rng).unwrap());
        }
        assert!((sum / 2000.).abs() < 0.15);
    }
    #[test]
    fn pdg_muon() {
        // PDG silicon table, 1 GeV kinetic energy row (rounded p).
        assert!((stopping(1.101 / 0.1056583755, 0.1056583755) / 0.2329 - 1.803).abs() < 0.01);
    }
    #[test]
    fn transport() {
        let sim = |seed, threshold| run(C, 0.5, 13, 300, threshold, seed, true).unwrap();
        let a = sim(42, 20);
        assert_eq!(a, sim(42, 20));
        assert_eq!(a["accepted"], 4);
        for point in a["scan"].as_array().unwrap() {
            let level = point["threshold"].as_u64().unwrap() as u32;
            assert_eq!(point["accepted"], sim(42, level)["accepted"]);
        }
        assert_eq!(sim(42, 900)["accepted"], 0);
        assert_eq!(a["points_m"], sim(42, 900)["points_m"]);
        assert_ne!(a["points_m"], sim(43, 20)["points_m"]);
        assert!(a["energy_residual_gev"].as_f64().unwrap().abs() < 1e-12);
        for hit in a["hits"].as_array().unwrap() {
            let v = &hit["position_m"];
            assert!(
                (v[0].as_f64().unwrap().hypot(v[1].as_f64().unwrap())
                    - hit["radius_m"].as_f64().unwrap())
                .abs()
                    < 1e-10
            );
        }
        let line = run(Config { bz_t: 0., ..C }, 0., 13, 300, 20, 42, false).unwrap();
        assert_eq!(line["points_m"][512][1], 0.);
        assert!(line["loss_kev"].as_f64().unwrap() > 400.);
        assert!(run(C, 0., 11, 300, 20, 42, true).is_err());
    }
}
