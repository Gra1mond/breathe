// Baku 0.7.5 Psychoscript. Shared mesh tools and roof ventilation for breathe.
// Metres, Blender Z up / -Y front. ba.export.glb converts these to Y up / +Z front.
import bpy from 'bpy';
import { Vector } from 'mathutils';

const D = bpy.data;
const C = bpy.context;
const PI = Math.PI;
const M = {};
function material(key, name, hex, roughness, metallic = 0) {
  const rgb = hex.match(/../g).map(v => {
    const n = parseInt(v, 16) / 255;
    return n <= .04045 ? n / 12.92 : ((n + .055) / 1.055) ** 2.4;
  });
  const m = D.materials.new(name);
  m.diffuse_color = [...rgb, 1];
  m.use_nodes = true;
  const inputs = m.node_tree.nodes.get('Principled BSDF').inputs;
  inputs.get('Base Color').default_value = [...rgb, 1];
  inputs.get('Roughness').default_value = roughness;
  inputs.get('Metallic').default_value = metallic;
  M[key] = m;
}
material('plinth', 'Terracotta coated plinth', '86716A', .79);
material('rubber', 'Graphite gaskets', '26323D', .86);
material('body', 'Blue green enamel', '537578', .56, .16);
material('panel', 'Deep enamel', '3F6469', .6, .12);
material('metal', 'Galvanised steel', '8EA5A6', .57, .33);
material('edge', 'Rolled steel highlights', 'B2C4C1', .51, .33);
material('amber', 'Ochre service plate', 'DBAA61', .66);

function seal(ob, key, smooth = false) {
  ob.data.materials.append(M[key]);
  if (smooth) ob.data.shade_smooth();
  return ob;
}
function mesh(name, vertices, faces, key, smooth = false) {
  const data = D.meshes.new(name);
  data.from_pydata(vertices, [], faces);
  data.update();
  const ob = D.objects.new(name, data);
  C.scene.collection.objects.link(ob);
  return seal(ob, key, smooth);
}
function active(name) {
  const ob = C.object;
  ob.name = name;
  return ob;
}
function ball(name, at, scale, key, tilt = 0, n = 24) {
  bpy.ops.mesh.primitive_uv_sphere_add({segments:n, ring_count:9, radius:1, location:at});
  const ob = active(name);
  ob.scale = scale;
  ob.rotation_euler[1] = tilt;
  return seal(ob, key, true);
}
function bevel(ob, width, segments = 3) {
  C.view_layer.objects.active = ob;
  const mod = ob.modifiers.new('Soft tooling', 'BEVEL');
  mod.width = width;
  mod.segments = segments;
  mod.harden_normals = true;
  bpy.ops.object.modifier_apply({modifier:mod.name});
}
function block(name, at, size, key, round, rx = 0, ry = 0, segments = 2) {
  bpy.ops.mesh.primitive_cube_add({size:1, location:at});
  const ob = active(name);
  ob.scale = size;
  bpy.ops.object.transform_apply({location:false, rotation:false, scale:true});
  ob.rotation_euler = [rx, ry, 0];
  if (round > 0) bevel(ob, round, segments);
  return seal(ob, key);
}
function plate(name, outline, thickness, key) {
  // The outline is listed counterclockwise seen from the front (-Y).
  const n = outline.length;
  const v = [...outline, ...outline.map(([x,y,z]) => [x,y+thickness,z])];
  const f = [Array.from({length:n},(_,i)=>i), Array.from({length:n},(_,i)=>2*n-1-i)];
  for (let i=0;i<n;i++) { const j=(i+1)%n; f.push([j,i,n+i,n+j]); }
  return mesh(name,v,f,key);
}
const power = (v,p) => Math.sign(v)*Math.abs(v)**p;
function loft(name, levels, n, key, exponent = 1, deform = (_, y) => y) {
  // Rows run bottom to top: [z, x, y, halfWidth, halfDepth].
  const v=[], f=[];
  for (const [z,x,y,w,d] of levels) for(let i=0;i<n;i++) {
    const t = i*2*PI/n;
    const u = w*power(Math.cos(t), exponent);
    const depth = d*power(Math.sin(t), exponent);
    v.push([x+u,y+deform(u,depth,z),z]);
  }
  for(let j=0;j<levels.length-1;j++) for(let i=0;i<n;i++) {
    const k=j*n+i, next=j*n+(i+1)%n;
    f.push([k,next,next+n,k+n]);
  }
  f.push(Array.from({length:n},(_,i)=>n-1-i));
  f.push(Array.from({length:n},(_,i)=>(levels.length-1)*n+i));
  return mesh(name,v,f,key,true);
}
function tube(name, points, radius, key, n = 10, aspect = 1) {
  const v=[], f=[];
  for(let j=0;j<points.length;j++) {
    const p = points[j], a=points[Math.max(0,j-1)], b=points[Math.min(points.length-1,j+1)];
    const t=Vector(b).sub(Vector(a)).normalized();
    const u=t.cross(Vector(Math.abs(t[1])>.9?[1,0,0]:[0,1,0])).normalized();
    const w=t.cross(u);
    const r=typeof radius==='number'?radius:radius[j];
    for(let i=0;i<n;i++) {
      const ang=2*PI*i/n;
      v.push(Vector(p).add(u.mul(r*Math.cos(ang))).add(w.mul(aspect*r*Math.sin(ang))).toArray());
    }
    if(j) for(let i=0;i<n;i++) {
      const k=(j-1)*n+i, next=(j-1)*n+(i+1)%n;
      f.push([k,next,next+n,k+n]);
    }
  }
  f.push(Array.from({length:n},(_,i)=>n-1-i));
  f.push(Array.from({length:n},(_,i)=>(points.length-1)*n+i));
  return mesh(name,v,f,key,true);
}
function cylinder(name, at, r, depth, key, front = false, n = 32) {
  bpy.ops.mesh.primitive_cylinder_add({vertices:n, radius:r, depth, location:at});
  const ob = active(name);
  if(front) ob.rotation_euler[0] = PI/2;
  bevel(ob, Math.min(.009,depth*.22), 2);
  return seal(ob, key);
}
function batch(name, build) {
  const before = new Set(Array.from(D.objects, ob=>ob.name));
  build();
  const parts = Array.from(D.objects).filter(ob => ob.type === 'MESH' && !before.has(ob.name));
  bpy.ops.object.select_all({action:'DESELECT'});
  for (const ob of parts) ob.select_set(true);
  C.view_layer.objects.active = parts[0];
  bpy.ops.object.join();
  const ob = active(name);
  bpy.ops.object.transform_apply({location:true,rotation:true,scale:true});
  // Solid PBR swatches: no UVs, textures, or tangents required.
  for (const uv of Array.from(ob.data.uv_layers)) ob.data.uv_layers.remove(uv);
  return ob.name;
}
function vent() {
  const B=block;
  B('Isolation curb', [0,0,.066],[1.22,.98,.132],'plinth',.036);
  B('Lower curb rim',[0,0,.034],[1.177,.937,.055],'panel',.018);
  B('Anti-vibration seal',[0,0,.148],[1.134,.878,.043],'rubber',.014);
  B('Sheet-metal body',[0,.013,.435],[1.092,.825,.564],'body',.052);
  B('Folded rain deck',[0,.008,.727],[1.15,.87,.091],'metal',.023);
  B('Grille gasket',[0,-.405,.434],[.916,.042,.442],'rubber',.019);
  B('Recess behind slats',[0,-.43,.435],[.856,.036,.386],'panel',.015);
  for(let j=0;j<6;j++) B('Pressed louvre',[0,-.454,.279+.063*j],
    [.818,.051,.035],j%2?'metal':'edge',.006,-.34);
  for(const s of [-1,1]) {
    B('Grille end rail',[s*.429,-.438,.434],[.039,.043,.419],'metal',.007);
    for(const z of [.252,.615]) cylinder('Grille screw',[s*.429,-.464,z],.012,.010,'rubber',true,12);
    B('End panel',[s*.545,.022,.433],[.019,.653,.432],'panel',.009);
    for(const z of [.34,.40,.46]) B('End-panel stiffener',[s*.557,.028,z],[.015,.44,.026],'body',.006);
  }
  B('Rear access cover',[0,.423,.429],[.78,.037,.4],'panel',.016);
  B('Rear service handle',[0,.461,.488],[.209,.045,.057],'rubber',.013);
  B('Nameplate',[0,-.432,.683],[.162,.021,.053],'amber',.006);
  for(const s of [-1,1]) B('Nameplate rule',[s*.027,-.444,.683],[.032,.006,.005],'rubber',.001);
  for(const s of [-1,1]) {
    const x=s*.263, y=s===-1?.068:.106, top=s===-1?1.24:1.137;
    cylinder('Duct mounting gasket',[x,y,.777],.165,.038,'rubber');
    cylinder('Bolted duct flange',[x,y,.801],.169,.035,'metal');
    for(let i=0;i<4;i++) {
      const a=(i+.5)*PI/2;
      cylinder('Flange fastener',[x+.144*Math.cos(a),y+.144*Math.sin(a),.825],.011,.015,'edge',false,6);
    }
    // A loft that doubles back down inside the mouth: a visibly open pipe with a closed recess.
    const profile=[[.808,.115],[.83,.128],[top-.115,.128],[top-.092,.135],
      [top-.063,.150],[top-.021,.150],[top,.144],[top,.111],
      [top-.021,.102],[top-.083,.100],[top-.145,.100]];
    loft('Rolled open exhaust stack',profile.map(([z,r])=>[z,x,y,r,r]),40,'metal');
    cylinder('Dark duct interior',[x,y,top-.142],.102,.013,'rubber',false,40);
    cylinder('Pipe compression band',[x,y,top-.117],.138,.027,'panel');
    B('Band clamp lug',[x,y-.140,top-.117],[.046,.028,.047],'edge',.006);
    cylinder('Clamp screw',[x,y-.158,top-.117],.012,.013,'rubber',true,12);
  }
}

export { batch, ball, block, cylinder, loft, material, mesh, plate, tube, vent };
