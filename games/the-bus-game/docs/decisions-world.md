# The world after the first playtest: decisions

| What | Decision | Why |
|---|---|---|
| Walls | Invisible boxes made from the carved shapes themselves (`Sim/Walls`), only while the bus stands (`Solid`) | A wall is where you see one; nobody writes boxes by hand; no collision with raw meshes |
| Ways | The way from the bus door to every card spot, handle, front door, pump and little house is cut free of boxes | A wall must never lock a player out of a task |
| Edge | Four invisible walls round every place where the bus stands. Who gets out all the same is set back inside | Nobody falls off the map, nobody is lost |
| Hall | The hall tells the road its box (`Road.hold`): nothing of the street stands in it, the road lies under its floor | Trunks, lamp and houses stood in the workshop |
| Two gates | The road begins behind one of the two gates and the bus swings over in the first 50 studs (`Road.side`) | The bus drove through the post between the gates |
