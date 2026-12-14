// Recolor existing monochrome strokes without turning empty SVG interiors into fills.
export function iconTint(hex: string): ColorFilter {
  const red=parseInt(hex.slice(1,3),16);
  const green=parseInt(hex.slice(3,5),16);
  const blue=parseInt(hex.slice(5,7),16);
  return new ColorFilter([0,0,0,0,red/255,0,0,0,0,green/255,0,0,0,0,blue/255,0,0,0,1,0]);
}
