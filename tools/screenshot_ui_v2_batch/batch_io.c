#include <moonbit.h>
#include <stdint.h>
#include <stdio.h>

MOONBIT_FFI_EXPORT int32_t ui_v2_write(
    moonbit_bytes_t path,
    moonbit_bytes_t data) {
  FILE *file = fopen((const char *)path, "wb");
  if (file == NULL) {
    return 1;
  }
  int32_t length = (int32_t)Moonbit_array_length(data);
  size_t written = fwrite(data, 1, (size_t)length, file);
  int close_status = fclose(file);
  if (written != (size_t)length || close_status != 0) {
    return 2;
  }
  return 0;
}
