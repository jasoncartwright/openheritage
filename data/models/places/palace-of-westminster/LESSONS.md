# Lessons for this place

- **The statues in Parliament Square were made by a program, not in OpenSCAD.** Each figure is a solid built from simple volumes, and then turned into a surface on a fine grid. Cloth thinner than the grid came out full of holes, so keep robes and coat tails at least twice as thick as it.
- **The fine laser survey is from 2012**, before the Weston Tower was built in 2018. `compare` fails the tower for that reason.
- **The survey sees through the glass roof over Portcullis House's courtyard**, so `compare` says that the middle is too high.
- **The Elizabeth Tower is just under the limit of 100,000 triangles.** To add a detail, take another away. Overlap pieces of different materials: a small gap between them adds the faces that they would otherwise hide.
- The published 91 m for the Central Tower doesn't fit the 2012 survey, which has its parapet at about 49 m. Photographs scaled from that put the tip at about 80 m. `compare` still marks it ✗, because the survey catches only parts of its thin stonework and includes the roofs that meet it.
- The palace, its river front and its Central Tower are three shape files on one plan, because one building can't have more than 100,000 triangles. `compare` measures each alone, so it reports the others as missing.
- If map pictures "didn't finish loading", look for an empty `build/palace-of-westminster/landscape` folder, which `survey` and `compare` leave behind. Remove it with `rmdir`.
- **Pictures from `screenshots` don't show a building's opening `view`**, because they frame each building afresh. For a tall tower, open its page too. With `center` at its foot, the top is out of sight. Put `center` on the ground beyond it, about half its height times tan(pitch) away from the camera, as the towers here do.
- **OpenStreetMap has the parapets of Westminster Bridge as walls**, and they were drawn on the bed of the river below it. Their ids are in the bridge's `osm`, which takes them off the map. Look for this at any other bridge.
- **The laser survey is good for an iron bridge**: it has the rise of the road, the tops of the lamps, which stand on the middle of each pier, and the ledges of the piers. It sees nothing under the road, so the arches came from photographs, scaled by what it has.
