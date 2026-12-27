import bpy from 'bpy';
// Open a copy of cartoon_car_model_ (1).blend in a fresh Baku session first.
const car = D.objects.get('CAR.001');
C.view_layer.objects.active = car;
for (const part of D.objects) part.select_set(part.type === 'MESH');
bpy.ops.object.join();
car.name = 'City coupe';
car.location = [0,0,0];
for (const vertex of car.data.vertices) {
  const [x,y,z] = Array.from(vertex.co);
  vertex.co = [(x-.008)*1.24,(y-.104)*1.24,(z-.0032)*1.24];
}
const mod = car.modifiers.new('Traffic LOD','DECIMATE');
mod.use_collapse_triangulate = true;
mod.ratio = .135;
bpy.ops.object.modifier_apply({modifier:mod.name});
const palette = [
 ['Night glass','253845'],['Coach paint','DB6153'],['Chrome','C4D5CF'],
 ['Tire','202835'],['Trim','434859'],['Signal','FFAD45'],['Lens','FFF2CD'],['Mirror','91B8BC']
];
for (let i=0;i<palette.length;i++) {
  const [name,hex]=palette[i], mat=D.materials.new(name);
  mat.diffuse_color=[...hex.match(/../g).map(s=>Math.pow(parseInt(s,16)/255,2.2)),1];
  mat.use_nodes = true;
  mat.node_tree.nodes.get('Principled BSDF').inputs.get('Base Color').default_value=Array.from(mat.diffuse_color);
  car.data.materials[i]=mat;
}
C.view_layer.update();
return await ba.export.glb({path:'game/models/city_coupe.glb',objects:[car.name]});
