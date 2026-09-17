import pya

layout = pya.Layout()
layout.read(input)
layer_index = layout.layer(128, 0)
count = sum(cell.shapes(layer_index).size() for cell in layout.each_cell())
print(f"POLYRES_128_0_SHAPES={count}")
if count != 0:
    raise SystemExit("B08_ERROR=polyres_present")
