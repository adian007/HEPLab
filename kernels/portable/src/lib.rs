//! Same synchronous, thread-local result ABI on native and wasm32.
//! Read exactly the returned byte count before the next call on that thread.
use heplab_physics::field_lab::{run, Config};
use std::cell::RefCell;

thread_local! {
    static OUTPUT: RefCell<String> = const { RefCell::new(String::new()) };
}

#[no_mangle]
pub extern "C" fn heplab_field_v1(
    pt_gev_c: f64,
    bz_t: f64,
    charge_e: i32,
    path_m: f64,
    intervals: u32,
) -> u32 {
    let result = run(
        Config {
            pt_gev_c,
            bz_t,
            charge_e,
            path_m,
            intervals,
        },
        || false,
    )
    .unwrap_or_else(|err| serde_json::json!({"error":err.to_string()}));
    OUTPUT.with_borrow_mut(|out| {
        *out = result.to_string();
        out.len() as u32
    })
}

#[no_mangle]
pub extern "C" fn heplab_result_v1() -> *const u8 {
    OUTPUT.with_borrow(|out| out.as_ptr())
}
/// Browser input uses [pt, eta, phi, mass] for each reconstructed muon.
#[cfg(target_arch = "wasm32")]
#[no_mangle]
pub extern "C" fn heplab_pair_mass_v1(
    pt1: f64,
    eta1: f64,
    phi1: f64,
    m1: f64,
    pt2: f64,
    eta2: f64,
    phi2: f64,
    m2: f64,
) -> f64 {
    use heplab_physics::FourVector;
    FourVector::from_pt_eta_phi_mass(pt1, eta1, phi1, m1)
        .and_then(|a| a.checked_add(FourVector::from_pt_eta_phi_mass(pt2, eta2, phi2, m2)?))
        .and_then(|v| v.physical_mass())
        .unwrap_or(f64::NAN)
}
#[cfg(target_arch = "wasm32")]
thread_local! {
    static BINS: RefCell<[u32;20]> = const { RefCell::new([0;20]) };
}

#[cfg(target_arch = "wasm32")]
#[no_mangle]
pub extern "C" fn heplab_peak_bins_v1() -> *mut u32 {
    BINS.with_borrow_mut(|bins| bins.as_mut_ptr())
}

#[cfg(target_arch = "wasm32")]
#[no_mangle]
pub extern "C" fn heplab_peak_v1() -> f64 {
    BINS.with_borrow(|bins| heplab_physics::teaching_peak::peak(bins).unwrap_or(f64::NAN))
}

#[no_mangle]
pub extern "C" fn heplab_tracker_v1(
    pt_gev_c: f64,
    bz_t: f64,
    charge_e: i32,
    path_m: f64,
    eta: f64,
    species: i32,
) -> u32 {
    let result = heplab_physics::field_lab::tracker(
        Config {
            pt_gev_c,
            bz_t,
            charge_e,
            path_m,
            intervals: 512,
        },
        eta,
        species,
    )
    .unwrap_or_else(|err| serde_json::json!({"error":err.to_string()}));
    OUTPUT.with_borrow_mut(|out| {
        *out = result.to_string();
        out.len() as u32
    })
}

#[no_mangle]
pub extern "C" fn heplab_silicon_v1(
    pt_gev_c: f64,
    bz_t: f64,
    charge_e: i32,
    path_m: f64,
    eta: f64,
    species: i32,
    um: u32,
    threshold: u32,
    seed: u32,
    scatter: u32,
) -> u32 {
    let result = heplab_physics::silicon::run(
        Config {
            pt_gev_c,
            bz_t,
            charge_e,
            path_m,
            intervals: 512,
        },
        eta,
        species,
        um,
        threshold,
        seed,
        scatter != 0,
    )
    .unwrap_or_else(|err| serde_json::json!({"error":err.to_string()}));
    OUTPUT.with_borrow_mut(|out| {
        *out = result.to_string();
        out.len() as u32
    })
}
#[no_mangle]
pub extern "C" fn heplab_silicon_v2(
    pt_gev_c: f64,
    bz_t: f64,
    charge_e: i32,
    path_m: f64,
    eta: f64,
    species: i32,
    um: u32,
    threshold: u32,
    seed: u32,
    scatter: u32,
) -> u32 {
    let result = heplab_physics::silicon::simulate(
        Config {
            pt_gev_c,
            bz_t,
            charge_e,
            path_m,
            intervals: 512,
        },
        eta,
        species,
        um,
        threshold,
        seed,
        scatter & 1 != 0,
        scatter & 2 != 0,
    )
    .unwrap_or_else(|err| serde_json::json!({"error":err.to_string()}));
    OUTPUT.with_borrow_mut(|out| {
        *out = result.to_string();
        out.len() as u32
    })
}

#[no_mangle]
pub extern "C" fn heplab_cascade_v1(mode: u32, energy: u32, depth: u32, seed: u32) -> u32 {
    let result = heplab_physics::cascade::simulate(mode, energy, depth, seed)
        .unwrap_or_else(|err| serde_json::json!({"error":err.to_string()}));
    OUTPUT.with_borrow_mut(|out| {
        *out = result.to_string();
        out.len() as u32
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Decode the thread-local payload exactly as a host does: length, then pointer.
    fn payload(length: u32) -> serde_json::Value {
        // SAFETY: the pointer and length come from the call just made on this thread.
        let bytes = unsafe { std::slice::from_raw_parts(heplab_result_v1(), length as usize) };
        serde_json::from_slice(bytes).expect("result is JSON")
    }

    #[test]
    fn field_result_reports_the_helix_radius() {
        let value = payload(heplab_field_v1(1.0, 2.0, -1, 4.0, 512));
        let radius = value["radius_m"].as_f64().expect("radius");
        assert!((radius - 1.667_820).abs() < 1e-5, "radius {radius}");
        assert_eq!(value["points_m"].as_array().expect("points").len(), 513);
    }

    #[test]
    fn invalid_input_is_returned_as_an_error_object() {
        let value = payload(heplab_field_v1(f64::NAN, 2.0, -1, 4.0, 512));
        assert!(value["error"].is_string());
    }
}
