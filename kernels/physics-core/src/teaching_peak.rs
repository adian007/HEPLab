//! Conditional multinomial teaching fit to 20 one-GeV bins over [81,101).
//! Fixed 2.5 GeV Gaussian sampled at bin centers plus a uniform continuum.
//! A coarse scan is deliberate. No precision mass or coverage interpretation.

pub fn peak(counts: &[u32; 20]) -> Option<f64> {
    let n: u64 = counts.iter().map(|&x| u64::from(x)).sum();
    if !(100..=4000).contains(&n) {
        return None;
    }
    let mut best = (0., 0.);
    for step in 0..=100 {
        let mean = 86. + f64::from(step) * 0.1;
        let mut pdf = [0.; 20];
        for (i, p) in pdf.iter_mut().enumerate() {
            *p = (-0.5 * ((81.5 + i as f64 - mean) / 2.5).powi(2)).exp();
        }
        let norm = pdf.iter().sum::<f64>();
        for k in 1..=50 {
            let f = f64::from(k) / 50.;
            let llr = counts
                .iter()
                .zip(pdf)
                .map(|(&c, p)| f64::from(c) * (1. - f + 20. * f * p / norm).ln())
                .sum::<f64>();
            if llr > best.0 {
                best = (llr, mean);
            }
        }
    }
    // Descriptive support guard only. The scan invalidates a simple chi-square interpretation.
    (best.0 >= 10. && best.1 > 86. && best.1 < 96.).then_some(best.1)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn rejects_flat_sparse_and_boundary_peaks() {
        assert_eq!(peak(&[10; 20]), None);
        let mut bins = [0; 20];
        bins[0] = 200;
        assert_eq!(peak(&bins), None);
        bins[0] = 0;
        bins[9] = 40;
        assert_eq!(peak(&bins), None);
        bins[9] = 100;
        bins[10] = 100;
        assert_eq!(peak(&bins), Some(91.));
    }
}
