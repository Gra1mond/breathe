// Baku 0.7.5 — run in a fresh session with this directory as script root.
// params.out is a directory inside the script root; params.preview adds turnarounds; params.houseOnly exports the house and its editable scene.
import { batch, vent } from './rooftop.js';
import { register, fittings, bag, bridge, cartoonCar, house, kiosk, ledTv, screenPedestal, shopFacade, skyline } from './props.js';

const startup = {Camera:'CAMERA', Cube:'MESH', Light:'LIGHT'};
const initial = Array.from(D.objects);
if (D.filepath || initial.some(ob=>startup[ob.name]!==ob.type))
  throw new Error('Use a fresh Baku session to export the art pack');
for (const ob of initial) D.objects.remove(ob,{do_unlink:true});
C.scene.display.shading.color_type = 'MATERIAL';
C.scene.display.shading.show_cavity = true;
C.scene.display.shading.cavity_type = 'BOTH';
const out = params.out;
const instruments = [
  ['register', [['Cash register', register]]],
  ['fittings', [['Cylinder hardware', fittings]]],
];
const assets = params.instrumentsOnly ? instruments : [
  ...instruments,
  ['air_bag',[['Air pouch',bag]], [0,0,.125], [.24,.57,.22]],
  ['bridge',[['Retractable bridge',bridge]], [0,0,-.08], [2.76,4.20,3.1]],
  ['kiosk',[['KioskBody',()=>kiosk('body')],['CanvasHem',()=>kiosk('hem'),[0,-.63,2.64]]],
    [0,.1,1.5], [2.55,5.0,2.03]],
  ['house',[['Fire-escape house',house]], [0,0,-8.45], [13,28,11]],
  ['shop_facade', [['Barrel storefront', shopFacade]], [0,0,1.42], [2.6,5.0,2.4]],
  ['led_tv',[['LED TV',ledTv]], [0,0,0], [1.35,2.4,.84]],
  ['screen_pedestal',[['Screen pedestal',screenPedestal]], [0,0,.50], [1.1,1.75,.95]],
  ['cartoon_car',[['CartoonCar',cartoonCar]], [0,0,.78], [2.4,3.8,1.8]],
  ['skyline',[['Distant masonry block',skyline]]],
  ['vent',[['Twin-stack roof ventilation',vent]], [0,0,.64], [1.3,2.1,1.25]],
];
const result={};
for(const [id, parts,target,offset] of assets) {
  if(params.shopOnly && id!=='shop_facade') continue;
  if(params.houseOnly && id!=='house') continue;
  const objects=parts.map(([name,build,at])=>{
    const object=batch(name,build);
    if(at) D.objects.get(object).location=at;
    return object;
  });
  C.view_layer.update();
  result[id]=await ba.export.glb({path:`${out}/${id}.glb`,objects});
  const geometry=result[id];
  if(geometry.degenerate_tris || geometry.non_manifold_edges)
    throw new Error(`${id}: ${geometry.non_manifold_edges} non-manifold edges, ${geometry.degenerate_tris} degenerate triangles`);
  if(id==='house' && geometry.triangles>25000)
    throw new Error(`House exceeds 25000 triangles: ${geometry.triangles}`);
  if(id==='shop_facade' && geometry.triangles>4000)
    throw new Error(`Shop facade exceeds 4000 triangles: ${geometry.triangles}`);
  if(params.preview && target) {
    const view=(label,dx,dy,dz)=>({label,location:[target[0]+dx,target[1]+dy,target[2]+dz],target,lens:46});
    const [x,y,z]=offset;
    await ba.render.contact_sheet({path:`${out}/${id}.png`,preset:'workbench',
      tile_width:444,tile_height:444,views:[view('Face',0,-Math.hypot(x,y),z*.23),
        view('Three-quarter',x,-y,z),view('Side',Math.hypot(x,y),0,z*.25),view('Back',-x,y,z)]});
  }
  for (const name of objects) D.objects.remove(D.objects.get(name),{do_unlink:true});
  if(params.houseOnly) {
    house();
    C.view_layer.update();
    await ba.session.save({path:`${out}/house.blend`,compress:true,copy:true});
    for(const ob of Array.from(D.objects)) D.objects.remove(ob,{do_unlink:true});
  }
}
return result;
