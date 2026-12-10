// What the parts of the fzx library tell each other, outside the C ABI: the
// frame processor (fzx_camera.cpp) reads the barcodes of the engine
// (fzx.cpp) without parsing the result buffer.

#ifndef FZX_INTERNAL_H
#define FZX_INTERNAL_H

#include "fzx.h"

#include <cstdint>
#include <vector>

// Where a barcode of the last fzx_read is: its four corners, as the result
// buffer has them (in the coordinates of the whole image), and whether it is
// a linear code.
struct FzxBox
{
	int32_t x[4];
	int32_t y[4];
	bool linear;
};

// The barcodes of the last successful fzx_read or fzx_read_file on `ctx`.
const std::vector<FzxBox>& fzx_boxes(const fzx_ctx* ctx);

#endif
