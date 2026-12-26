// Copy the thread-local UTF-8 result before starting another calculation.
export async function fieldEngine(bytes) {
  const { instance } = await WebAssembly.instantiate(bytes);
  const api = instance.exports;
  const decoder = new TextDecoder();
  return ({ pt_gev_c, bz_t, charge_e, path_m, intervals }) => {
    if (![pt_gev_c, bz_t, path_m].every(Number.isFinite) ||
        ![-1, 1].includes(charge_e) || !Number.isInteger(intervals) ||
        intervals < 2 || intervals > 2048) throw new RangeError("Invalid experiment parameters");
    const size = api.heplab_field_v1(pt_gev_c, bz_t, charge_e, path_m, intervals);
    const data = new Uint8Array(api.memory.buffer, api.heplab_result_v1(), size);
    const result = JSON.parse(decoder.decode(data));
    if (result.error) throw new RangeError(result.error);
    return result;
  };
}
