#include <stdint.h>
#include <stdio.h>

extern uint32_t heplab_field_v1(double, double, int32_t, double, uint32_t);
extern const char *heplab_result_v1(void);

int main(void) {
    const double momenta[] = {0.1, 1.0, 100.0};
    const double fields[] = {-3.8, 0.0, 1e-9, 2.0};
    for (int i = 0; i < 3; ++i) {
        for (int j = 0; j < 4; ++j) {
            for (int q = -1; q <= 1; q += 2) {
                uint32_t n = heplab_field_v1(momenta[i], fields[j], q, 4., 128);
                if (fwrite(heplab_result_v1(), 1, n, stdout) != n) return 1;
                putchar('\n');
            }
        }
    }
    return 0;
}
