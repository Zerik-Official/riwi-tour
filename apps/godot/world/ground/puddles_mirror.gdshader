// Puddles that mirror the street too, for the richest tier.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#define MIRROR
#include "res://world/ground/puddles.gdshaderinc"
