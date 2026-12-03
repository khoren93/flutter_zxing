// The core as the C++ sides of the plugin see it.
#include "zxc.h"

int main() {
  zxc_converter* converter = zxc_converter_create();
  zxc_converter_free(converter);
  return zxc_now() > 0 ? 0 : 1;
}
