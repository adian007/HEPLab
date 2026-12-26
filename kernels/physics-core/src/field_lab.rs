//! Uniform axial field experiment. Paths are measured from the origin in vacuum.
use crate::{finite, propagate_uniform_bz, require, FourVector, Result, TrackState};
use serde::Deserialize;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};

const MODEL: &str = "uniform-muon-v1";
const MUON_MASS: f64 = 0.105_658_375_5;

#[derive(Clone, Copy, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Config {
    pub pt_gev_c: f64,
    pub bz_t: f64,
    pub charge_e: i32,
    pub path_m: f64,
    pub intervals: u32,
}

impl Config {
    fn digest(self) -> String {
        let hash = Sha256::new()
            .chain_update(MODEL)
            .chain_update(self.pt_gev_c.to_be_bytes())
            .chain_update(self.bz_t.to_be_bytes())
            .chain_update(self.charge_e.to_be_bytes())
            .chain_update(self.path_m.to_be_bytes())
            .chain_update(self.intervals.to_be_bytes())
            .finalize();
        format!("{hash:x}")
    }
}

pub fn run(config: Config, cancelled: impl FnMut() -> bool) -> Result<Value> {
    solve(config, 0., MUON_MASS, cancelled)
}

fn solve(
    config: Config,
    eta: f64,
    mass: f64,
    mut cancelled: impl FnMut() -> bool,
) -> Result<Value> {
    let Config {
        pt_gev_c,
        bz_t,
        charge_e,
        path_m,
        intervals,
    } = config;
    finite(&[pt_gev_c, bz_t, path_m])?;
    require(
        (0.1..=1000.).contains(&pt_gev_c)
            && bz_t.abs() <= 10.
            && matches!(charge_e, -1 | 1)
            && path_m > 0.
            && path_m <= 20.
            && (2..=2048).contains(&intervals),
        "field laboratory parameter outside v1 range",
    )?;
    let initial = TrackState {
        position: [0.; 3],
        momentum: FourVector::from_pt_eta_phi_mass(pt_gev_c, eta, 0., mass)?,
        charge: charge_e.into(),
        time_ns: 0.,
    };
    let mut points = Vec::with_capacity(intervals as usize + 1);
    let mut drift: f64 = 0.;
    let mut state = initial;
    for i in 0..=intervals {
        require(!cancelled(), "field laboratory cancelled")?;
        state = propagate_uniform_bz(initial, path_m * f64::from(i) / f64::from(intervals), bz_t)?;
        points.push(state.position);
        drift = drift.max((state.momentum.momentum() - initial.momentum.momentum()).abs());
    }
    let radius = if bz_t == 0. {
        None
    } else {
        let r = pt_gev_c / (crate::CURVATURE * bz_t.abs());
        finite(&[r])?;
        Some(r)
    };
    require(state.time_ns > 0., "flight time underflow")?;
    Ok(json!({
        "version":1,
        "config":{"version":1,"model":MODEL,"pt_gev_c":pt_gev_c,"bz_t":bz_t,
                  "charge_e":charge_e,"path_m":path_m,"intervals":intervals},
        "points_m":points, "flight_ns":state.time_ns, "radius_m":radius,
        "max_momentum_drift_gev_c":drift,
        "provenance":{"version":1,"model":MODEL,
            "backend":if cfg!(target_arch="wasm32") {"rust-wasm"} else {"rust-native"},
            "units":{"position":"m","time":"ns","momentum":"GeV/c","field":"T","charge":"e"},
            "numerical_settings":{"solver":"analytic-f64","intervals":intervals},
            "config_sha256":config.digest(),"validation":"tested","seed":null,
            "sources":["Synthetic initial state","https://pdg.lbl.gov/2025/listings/rpp2025-list-muon.pdf"],
            "limitations":["Uniform axial field in vacuum. No material, decay or detector response."]
        }
    }))
}

/// First outward intersections with ideal concentric cylinders, half-length 2 m.
/// Masses in GeV/c^2, rounded from PDG particle listings.
pub fn tracker(c: Config, eta: f64, species: i32) -> Result<Value> {
    require(eta.abs() <= 3., "invalid pseudorapidity")?;
    require(matches!(species, 11 | 13 | 211 | 2212), "invalid species")?;
    let mass = particle_mass(species);
    let mut r = solve(c, eta, mass, || false)?;
    let model = "ideal-barrel-v1";
    let hash = Sha256::new()
        .chain_update(model)
        .chain_update(c.digest())
        .chain_update(eta.to_be_bytes())
        .chain_update(species.to_be_bytes())
        .finalize();
    let momentum = FourVector::from_pt_eta_phi_mass(c.pt_gev_c, eta, 0., mass)?;
    let initial = TrackState {
        position: [0.; 3],
        momentum,
        charge: c.charge_e.into(),
        time_ns: 0.,
    };
    let mut hits = Vec::new();
    let layers = [0.25, 0.5, 0.75, 1.0];
    for radius in layers {
        // Radial displacement = 2R sin(s_transverse / 2R).
        let u = radius * crate::CURVATURE * c.bz_t.abs() / (2. * c.pt_gev_c);
        if u > 1. {
            break;
        }
        let path = radius * eta.cosh() * if u == 0. { 1. } else { u.asin() / u };
        if path > c.path_m || radius * eta.sinh().abs() > 2. {
            break;
        }
        let hit = propagate_uniform_bz(initial, path, c.bz_t)?;
        if hit.position[2].abs() > 2. {
            break;
        }
        hits.push(json!({"radius_m":radius,"position_m":hit.position,"path_m":path,"time_ns":hit.time_ns}));
    }
    r["config"]["model"] = json!(model);
    r["config"]["eta"] = json!(eta);
    r["config"]["abs_pdg"] = json!(species);
    r["provenance"]["model"] = json!(model);
    r["provenance"]["config_sha256"] = json!(format!("{hash:x}"));
    r["provenance"]["units"]["energy"] = json!("GeV");
    r["provenance"]["sources"] = json!([
        "Synthetic initial state",
        "https://pdg.lbl.gov/2025/listings/contents_listings.html"
    ]);
    r["provenance"]["limitations"]=json!(["Uniform field in vacuum. Ideal first barrel crossings only. No decay, scattering, energy loss or sensor response."]);
    r["energy_gev"] = json!(momentum.energy);
    r["beta"] = json!(momentum.momentum() / momentum.energy);
    r["pz_gev_c"] = json!(momentum.pz);
    r["layers_m"] = json!(layers);
    r["half_length_m"] = json!(2.);
    r["hits"] = json!(hits);
    Ok(r)
}

pub(crate) fn particle_mass(species: i32) -> f64 {
    match species {
        11 => 0.00051099895,
        13 => MUON_MASS,
        211 => 0.13957039,
        2212 => 0.93827208816,
        _ => unreachable!(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const CASE: Config = Config {
        pt_gev_c: 1.,
        bz_t: 2.,
        charge_e: 1,
        path_m: 2.,
        intervals: 64,
    };

    #[test]
    fn barrel() {
        let line = tracker(Config { bz_t: 0., ..CASE }, 0., 13).unwrap();
        assert_eq!(line["hits"][3]["position_m"], json!([1., 0., 0.]));
        let a = tracker(CASE, 0.6, 13).unwrap();
        let b = tracker(CASE, -0.6, 2212).unwrap();
        assert!(b["flight_ns"].as_f64() > a["flight_ns"].as_f64());
        assert_eq!(a["hits"].as_array().unwrap().len(), 4);
        for h in a["hits"].as_array().unwrap() {
            let v = &h["position_m"];
            assert!(
                (v[0].as_f64().unwrap().hypot(v[1].as_f64().unwrap())
                    - h["radius_m"].as_f64().unwrap())
                .abs()
                    < 1e-12
            );
            assert!(
                (v[2].as_f64().unwrap() - h["path_m"].as_f64().unwrap() * 0.6_f64.tanh()).abs()
                    < 1e-12
            );
        }
        assert_eq!(
            tracker(
                Config {
                    pt_gev_c: 0.1,
                    bz_t: 10.,
                    ..CASE
                },
                0.,
                11
            )
            .unwrap()["hits"],
            json!([])
        );
        assert_eq!(
            tracker(
                Config {
                    path_m: 10.,
                    ..CASE
                },
                3.,
                211
            )
            .unwrap()["hits"],
            json!([])
        );
        assert!(tracker(CASE, f64::NAN, 13).is_err());
        assert!(tracker(CASE, 0., 12).is_err());
    }

    #[test]
    fn charge_reversal_and_line_limit() {
        let first = run(CASE, || false).unwrap();
        let reversed = run(
            Config {
                charge_e: -1,
                ..CASE
            },
            || false,
        )
        .unwrap();
        let line = run(Config { bz_t: 0., ..CASE }, || false).unwrap();
        assert_eq!(line["points_m"][64], json!([2., 0., 0.]));
        assert!(line["radius_m"].is_null());
        assert!(first["max_momentum_drift_gev_c"].as_f64().unwrap() < 1e-14);
        for i in 0..=64 {
            assert_eq!(
                first["points_m"][i][1].as_f64().unwrap(),
                -reversed["points_m"][i][1].as_f64().unwrap()
            );
        }
    }
    #[test]
    fn rejects_excess_work_and_cancels_without_partial_output() {
        assert!(run(
            Config {
                intervals: u32::MAX,
                ..CASE
            },
            || false
        )
        .is_err());
        let mut n = 0;
        assert!(run(CASE, || {
            n += 1;
            n == 8
        })
        .is_err());
        assert_eq!(n, 8);
    }
}
