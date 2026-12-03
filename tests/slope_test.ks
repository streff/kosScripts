// slope_test - check the terrain maths anywhere (even on the KSC pad):
// prints the slope under the ship and the nearest flat spot.
//   runpath("0:/tests/slope_test").          default: flatter than 5 deg
//   runpath("0:/tests/slope_test", 2).       stricter
@lazyglobal off.
parameter maxSlope is 5.
runoncepath("0:/lib/lib_util").
runoncepath("0:/lib/lib_land").
print "Slope here: " + round(slope_at(ship:geoposition), 2) + " deg".
local spot is find_flat_spot(ship:geoposition, maxSlope).
print "Flat spot: " + round(spot:lat, 4) + ", " + round(spot:lng, 4)
  + " (" + round(geo_dist(ship:geoposition, spot)) + " m away, slope "
  + round(slope_at(spot), 2) + " deg)".
