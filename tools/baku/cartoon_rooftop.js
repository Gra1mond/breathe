// Baku 0.7.5 • Blender-only art study. Run in a fresh session.
import bpy from 'bpy';
import { Vector } from 'mathutils';
import { bag, house, kiosk } from './props.js';
import { ball, batch, block, cylinder, loft, material, mesh, plate, tube, vent } from './rooftop.js';

const startup = {Camera:'CAMERA', Cube:'MESH', Light:'LIGHT'};
const initial = Array.from(D.objects);
if (D.filepath || initial.some(ob=>startup[ob.name]!==ob.type))
  throw new Error('Use a fresh Baku session for the Baku rooftop preview');
for (const ob of initial) D.objects.remove(ob,{do_unlink:true});

const palette = [
  ['stucco','E6A081'], ['coping','F6D7AA'], ['tile','E2AF96'], ['grout','C78B7D'],
  ['railing','244C59'], ['trim','87CEC0'],
  ['plant','587E73'], ['leaf','90BE8E'], ['coral','D97A70'], ['dark','274456'], ['ivory','FFF1CD'],
  ['city','8D9CA3'], ['coast','B9C8B6'], ['park','9ABB9E'], ['water','72BCD1'],
  ['wave','A6DAE1'], ['tower','76A8BC'], ['towerLight','A0CBD3'], ['towerDark','598FA8'],
  ['cloud','FFFCED'], ['cloudShade','BEDDE9'], ['sunEdge','F3B951'], ['sunCore','FFE684'],
  ['sunGlint','FFF4B8'], ['paper','B1C8BD'], ['stand','6D958E'],
];
for(const [key,hex] of palette) material(key,key,hex,.83);

const C3 = hex=>[...hex.match(/../g).map(hex=>{
  const c=parseInt(hex,16)/255;
  return c<=.04045?c/12.92:((c+.055)/1.055)**2.4;
}),1];
function emission(mat,hex) {
  mat.use_nodes=true;
  const tree=mat.node_tree;
  const glow=tree.nodes.new('ShaderNodeEmission');
  glow.inputs.get('Color').default_value=C3(hex);
  tree.links.new(glow.outputs.get('Emission'),tree.nodes.get('Material Output').inputs.get('Surface'));
}
for (const key of ['cloud','cloudShade','sunEdge','sunCore','sunGlint','water','wave']) {
  emission(D.materials.get(key),palette.find(([id])=>id===key)[1]);
}

const B=block;
function point(ob,target) {
  ob.rotation_euler=Vector(target).sub(ob.location).to_track_quat('-Z','Y').to_euler();
}
function mount(name, build, at, scale=[1,1,1], turn=0) {
  const ob=D.objects.get(batch(name,build));
  ob.location=at;
  ob.scale=scale;
  ob.rotation_euler[2]=turn;
  return ob;
}
function light(scene,name,type,at,target,energy,hex,size) {
  const data=D.lights.new(name,type);
  data.color=C3(hex).slice(0,3);
  data.energy=energy;
  if(type==='SUN') data.angle=size;
  else data.size=size;
  const ob=D.objects.new(name,data);
  scene.collection.objects.link(ob);
  ob.location=at;
  point(ob,target);
}
function camera(scene,name,at,target,lens) {
  const data=D.cameras.new(name);
  data.lens=lens;
  data.clip_start=.015;
  data.clip_end=280;
  const ob=D.objects.new(name,data);
  scene.collection.objects.link(ob);
  ob.location=at;
  point(ob,target);
  return ob;
}
function setup(scene,name,hex) {
  scene.name=name;
  scene.render.engine='CYCLES';
  scene.cycles.samples=24;
  scene.cycles.use_denoising=true;
  scene.render.resolution_x=1440;
  scene.render.resolution_y=900;
  scene.render.resolution_percentage=100;
  scene.render.image_settings.file_format='PNG';
  scene.view_settings.view_transform='Standard';
  scene.world=D.worlds.new(`${name} • World`);
  scene.world.use_nodes=true;
  const bg=scene.world.node_tree.nodes.get('Background');
  bg.inputs.get('Color').default_value=C3(hex);
  bg.inputs.get('Strength').default_value=.34;
  scene.display.shading.color_type='MATERIAL';
  scene.display.shading.show_cavity=true;
  scene.display.shading.cavity_type='BOTH';
}
function text(name,value,at,size,key) {
  const data=D.curves.new(name,'FONT');
  data.body=value;
  data.align_x='CENTER';
  data.align_y='CENTER';
  data.size=size;
  data.extrude=.001;
  data.materials.append(D.materials.get(key));
  const ob=D.objects.new(name,data);
  C.scene.collection.objects.link(ob);
  ob.location=at;
  ob.rotation_euler[0]=Math.PI/2;
}
function smoothOutline(points, subdivisions=5) {
  const n=points.length;
  return points.flatMap((b,i)=>{
    const a=points[(i+n-1)%n], c=points[(i+1)%n], d=points[(i+2)%n];
    return Array.from({length:subdivisions},(_,j)=>{
      const t=j/subdivisions, t2=t*t, t3=t2*t;
      return b.map((q,k)=>.5*(2*q+(-a[k]+c[k])*t+(2*a[k]-5*q+4*c[k]-d[k])*t2+
        (-a[k]+3*q-3*c[k]+d[k])*t3));
    });
  });
}
function cloud(name,[x,y,z],w,h,turn=1) {
  const cap=[[-1,-.22],[-.84,.14],[-.62,.14],[-.48,.58],[-.22,.68],[.02,.46],
    [.24,.88],[.50,.78],[.63,.37],[.84,.28],[1,-.06],[.87,-.39],[.29,-.48],[-.36,-.43],[-.82,-.42]];
  const shade=[[-.91,-.20],[-.59,-.22],[-.34,-.14],[.02,-.27],[.35,-.26],[.63,-.10],
    [.94,-.07],[.81,-.32],[.24,-.43],[-.38,-.38],[-.80,-.37]];
  for(const [label,profile,offset,key] of [['Puffy cap',cap,0,'cloud'],['Blue underside',shade,-.025,'cloudShade']]) {
    const points=smoothOutline(profile).map(([u,v])=>[x+turn*w*u,y+offset,z+h*v]);
    if(turn>0) points.reverse();
    plate(`${name} • ${label}`,points,.015,key);
  }
}
function sun([x,y,z]) {
  const disc=(name,dx,dz,r,depth,key)=>cylinder(name,[x+dx,y+depth,z+dz],r,.06,key,true,64);
  disc('Sun • Amber edge',0,0,2.21,0,'sunEdge');
  disc('Sun • Butter-yellow disc',-.08,.10,2.02,-.055,'sunCore');
  for(let i=0;i<9;i++) {
    const t=(i+.17)*Math.PI*2/9, c=Math.cos(t), s=Math.sin(t), r=3.19+(i%3)*.15;
    tube('Sun • Rounded ray',[[x+c*2.58,y,z+s*2.58],[x+c*r,y,z+s*r]],
      [.153,.085],'sunEdge',12);
  }
  tube('Sun • Painted glint',[[-1.36,.82],[-1.18,1.14],[-.89,1.38],[-.55,1.49]].map(([u,v])=>
    [x+u,y-.099,z+v]),[.04,.091,.084,.029],'sunGlint',12);
}
function backdrop() {
  material('sky','Illustrated turquoise sky','76C2E4',1);
  const {nodes,links}=D.materials.get('Illustrated turquoise sky').node_tree;
  const tex=nodes.new('ShaderNodeTexCoord');
  const sep=nodes.new('ShaderNodeSeparateXYZ');
  const ramp=nodes.new('ShaderNodeValToRGB');
  const glow=nodes.new('ShaderNodeEmission');
  const stops=[[0,'D8ECE4'],[.33,'C5E7EB'],[.63,'7FC9E9'],[1,'409FD0']];
  for(const [i,[p,hex]] of stops.entries()) {
    const e=i===0?ramp.color_ramp.elements[0]:i===stops.length-1?ramp.color_ramp.elements[1]:ramp.color_ramp.elements.new(p);
    e.position=p;
    e.color=C3(hex);
  }
  links.new(tex.outputs.get('Generated'),sep.inputs.get('Vector'));
  links.new(sep.outputs.get('Z'),ramp.inputs.get('Fac'));
  links.new(ramp.outputs.get('Color'),glow.inputs.get('Color'));
  links.new(glow.outputs.get('Emission'),nodes.get('Material Output').inputs.get('Surface'));
  mesh('Sky • Painted gradient',[[-260,116,-58],[260,116,-58],[260,116,101],[-260,116,101]],[[0,1,2,3]],'sky');
}
function flame(name,[x,y,z],w,h,lean,key) {
  const shape=[[0,0,.67],[.20,.08,1],[.43,.24,.94],[.67,.50,.77],[.85,.80,.51],[.96,.98,.26],[1,1,.07]];
  const ob=loft(name,shape.map(([p,s,r])=>[z+h*p,x+lean*s,y,w*r,w*.48*r]),32,key,.85);
  // Painted facade ribbons give the curved glass a readable silhouette at horizon scale.
  for(const k of [-.58,-.19,.20,.55]) {
    const path=shape.map(([p,s,r])=>[x+lean*s+k*w*r,y-w*.48*r*(1-k*k)**.5-.06,z+h*p]);
    tube(`${name} • Glazing rib`,path,.055,'towerLight',8);
  }
  return ob;
}
function rails(label,x0,x1,y) {
  B(`${label} • Rounded top`,[(x0+x1)/2,y,1.065],[x1-x0+.1,.105,.13],'railing',.044);
  B(`${label} • Cap highlight`,[(x0+x1)/2,y,1.137],[x1-x0+.08,.043,.023],'trim',.008);
  B(`${label} • Lower beam`,[(x0+x1)/2,y,.31],[x1-x0+.08,.065,.085],'railing',.024);
  const count=Math.ceil((x1-x0)/.95);
  for(let i=0;i<=count;i++) {
    const x=x0+(x1-x0)*i/count;
    B(`${label} • Upright`,[x,y,.61],[.093,.085,.87],'railing',.025);
  }
}
function terrace() {
  B('Rooftop • Stucco building',[-3.35,0,-9.0],[13.4,8.7,17.4],'stucco',.31,0,0,3);
  for(const y of [-4.42,4.42]) for(const x of [-8.65,-6.5,-4.35,-2.2,-.05,2.1]) {
    for(const z of [-2.28,-4.51,-6.75]) {
      B('Rooftop • Window surround',[x,y,z],[1.15,.24,1.54],'coping',.10,0,0,3);
      B('Rooftop • Recessed glazing',[x,y*1.03,z+.035],[.91,.074,1.24],'railing',.071);
      B('Rooftop • Painted sash',[x,y*1.04,z-.12],[.92,.032,.075],'trim',.015);
    }
  }
  B('Rooftop • Rolled cornice',[-3.35,0,-.43],[13.84,9.15,.47],'coping',.145,0,0,3);
  B('Rooftop • Coping shadow',[-3.35,0,-.16],[13.68,9.01,.17],'grout',.06);
  B('Rooftop • Terracotta tiles',[-3.35,0,-.057],[13.53,8.91,.114],'tile',.048);
  for(const x of [-8.62,-6.85,-5.1,-3.35,-1.59,.16,1.92])
    B('Rooftop • Tile joint',[x,0,.001],[.021,8.70,.004],'grout',.001);
  for(const y of [-2.95,-1.47,0,1.47,2.95])
    B('Rooftop • Tile joint',[-3.35,y,.002],[13.36,.020,.004],'grout',.001);
  rails('Front guardrail',-9.94,3.16,-4.29);
  rails('Back guardrail',-9.94,3.16,4.29);
  for(const x of [-9.94,3.16]) mount('Side guardrail',()=>rails('Side',-4.28,4.28,0),[x,0,0],[1,1,1],Math.PI/2);
  mount('Air kiosk',()=>kiosk('body'),[-5.45,1.25,0]);
  mount('Air kiosk • Canvas hem',()=>kiosk('hem'),[-5.45,.62,2.64]);
  text('Kiosk sign','AIR  /  BAKU',[-5.45,.771,.635],.21,'ivory');
  mount('Roof vent',vent,[-8.44,-2.29,0]);
  mount('Roof vent',vent,[-.38,2.93,0]);
  const [x,y]=[-1.14,.43];
  B('Air meter • Foot',[x,y,.09],[.78,.54,.18],'dark',.048);
  B('Air meter • Post',[x,y,.72],[.18,.20,1.35],'railing',.042);
  B('Air meter • Bezel',[x,y,1.57],[1.67,.23,.94],'coping',.09,0,0,3);
  B('Air meter • Screen',[x,y-.123,1.57],[1.52,.048,.79],'dark',.068);
  text('Air meter • Header','WORLD AIR',[x,y-.15,1.81],.162,'ivory');
  text('Air meter • Digits','100%',[x,y-.15,1.49],.36,'trim');
  for(const x of [-8.92,-7.02,1.82]) {
    B('Rooftop • Planter',[x,2.81,.21],[1.19,.57,.42],'coral',.10);
    for(let i=0;i<3;i++) ball('Rooftop • Leaf',[x-.37+i*.37,2.81,.52],[.28,.25,.27+i*.038],i%2?'plant':'leaf',i*.31-.27,16);
  }
}

const city=C.scene;
setup(city,'01 · Baku rooftops','A7CEE5');
backdrop();
mount('Street block • Terrace',terrace,[0,0,0]);
const neighbor=mount('Apricot neighbor',house,[6.08,4.54,-1.62],[1.20,1.23,.91],-.095);
const finishes = new Map([
  ['Apricot stucco',['Pink stucco','Seafoam stucco']],
  ['Peach stonework',['Peach plaster bands','Pale sage stone']],
  ['Baked clay stucco shadow',['Terracotta stucco shadow','Deep sage stucco shadow']],
  ['Warm amber rooftop',['Warm mauve rooftop','Dusty blue rooftop']],
]);
for(const [name,color,at,scale,angle] of [
  ['Rose apartments',0,[-11.9,10.8,-3.49],[1.19,1.49,.79],.15],
  ['Sage apartments',1,[-3.93,14.2,-4.8],[1.11,1.18,.72],.095],
  ['Rose waterfront',0,[13,15.3,-5.4],[1.47,1.35,.67],-.15],
  ['Sage waterfront',1,[1.85,25.4,-6.45],[1.05,1.30,.64],.11],
]) {
  const ob=D.objects.new(name,neighbor.data);
  city.collection.objects.link(ob);
  ob.location=at;
  ob.scale=scale;
  ob.rotation_euler[2]=angle;
  for(const slot of ob.material_slots) {
    const finish=finishes.get(slot.material.name);
    if(!finish) continue;
    slot.link='OBJECT';
    slot.material=D.materials.get(finish[color]);
  }
}
B('Caspian • Water',[-7,45,-18],[320,146,.29],'water',.075);
B('Old town • City base',[-16.0,-3,-17.75],[79,61,.65],'city',.28);
B('Old town • Waterfront edge',[-16.0,27,-17.61],[79.8,3.3,.81],'coast',.36);
B('Boulevard • Park',[1.7,25.35,-17.09],[35.6,2.8,.62],'park',.22);
for(const [x,y,w] of [[23,43,7],[-18,37,4],[14,56,9],[-39,46,8],[27,60,10],[-24,65,12],[2,46,5]])
  B('Caspian • Painted ripple',[x,y,-17.84],[w,.12,.015],'wave',.007);
B('Flame Towers • Coastal headland',[-25,41,-16.5],[22,13,2.9],'coast',1.4);
flame('Flame Towers • West',[-30,45,-16],2.72,15.9,-1.1,'towerDark');
flame('Flame Towers • East',[-21.05,44,-16],2.54,15.05,1.9,'towerLight');
flame('Flame Towers • Central',[-26,40,-16],2.70,18.7,2.4,'tower');
cloud('Cloud 01',[-43,69,14.8],7.3,2.5,-1);
cloud('Cloud 02',[-23,63,9.6],5.9,2.0);
cloud('Cloud 03',[1,74,14.9],6.7,2.5,-1);
cloud('Cloud 04',[22,74,7.1],7.6,1.6);
cloud('Cloud 05',[-8.7,75,20.8],3.7,1.06);
cloud('Cloud 06',[32,82,16.4],5.4,2.0,-1);
sun([11.4,70,16.8]);
light(city,'Golden afternoon','SUN',[-10,-16,19],[0,3,0],2.05,'FFF0D6',.11);
light(city,'Large rooftop bounce','AREA',[2,-2,10],[-2,1,0],780,'C5ECFF',12);
city.camera=camera(city,'Camera • Waterfront',[9,-23,8.5],[-.4,8,1.70],30);
camera(city,'Camera • At the kiosk',[-2.35,-3.8,1.66],[-2.4,4.5,2.75],22);

const pouches=D.scenes.new('02 · Air pouch studies');
C.window.scene=pouches;
setup(pouches,'02 · Air pouch studies','C3E6E2');
B('Bag study • Seamless tabletop',[0,2,-.08],[24,24,.16],'paper',.06);
for(const [i,fill,label] of [[0,0,'EMPTY'],[1,.5,'HALF FULL'],[2,1,'FULL']]) {
  const x=(i-1)*.51;
  B(`Plinth • ${label}`,[x,0,.043],[.405,.32,.086],'stand',.028,0,0,3);
  mount(`Pouch • ${label}`,()=>bag(fill),[x,0,.086],[1,1,1],-.34);
  text(`Caption • ${label}`,label,[x,-.161,.042],.026,'ivory');
}
light(pouches,'Softbox warm','AREA',[-.71,-1.18,1.42],[0,0,.16],54,'FFF1D9',1.42);
light(pouches,'Softbox cool','AREA',[.84,.61,1.06],[0,0,.16],40,'B6ECFF',.89);
pouches.camera=camera(pouches,'Camera • Air pouch lineup',[.026,-1.86,.724],[0,0,.155],43);

C.window.scene=city;
C.view_layer.update();
for(const screen of Array.from(D.screens)) for(const area of Array.from(screen.areas)) {
  if(area.type!=='VIEW_3D') continue;
  const space=area.spaces.active;
  space.region_3d.view_perspective='CAMERA';
  space.region_3d.view_camera_zoom=5;
  space.overlay.show_overlays=false;
  space.shading.color_type='MATERIAL';
}
await ba.session.save({path:`${params.out}/baku_rooftops.blend`,compress:true,copy:true});
return {scenes:[city.name,pouches.name]};
