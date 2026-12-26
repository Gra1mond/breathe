// Baku 0.7.5 Psychoscript. Run in an empty session: ba script rooftop.js --root OUT
// Original meshes authored for breathe from docs/references/vendors.png and world.gd.
// Metres, Blender Z up / -Y front. ba.export.glb converts these to Y up / +Z front.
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
material('navy', 'Midnight navy wool', '242B39', .86);
material('slate', 'Blue charcoal wool', '333946', .86);
material('lapA', 'Navy twill facings', '343D4E', .8);
material('lapB', 'Slate twill facings', '454D5A', .8);
material('welt', 'Dark binding and horn buttons', '191D28', .63);
material('ivory', 'Warm ivory poplin', 'E9DCC2', .82);
material('shirt', 'Poplin in shadow', 'ADA698', .86);
material('tieA', 'Petrol silk', '326063', .57);
material('tieB', 'Oxide silk', '67454C', .57);
material('trousers', 'Dense charcoal suiting', '252631', .93);
material('boots', 'Satin boot leather', '26242A', .53);
material('sample', 'Petrol sample cylinder', '52878D', .52, .28);
material('skinA', 'Bronze skin', 'BD7957', .68);
material('skinB', 'Peach skin', 'DDA37E', .68);
material('blushA', 'Warm skin accents', '995643', .76);
material('blushB', 'Peach skin accents', 'B77560', .76);
material('lipA', 'Bronze lower lip', 'AC694F', .72);
material('lipB', 'Peach lower lip', 'C5896F', .72);
material('crease', 'Mouth and nostril shadow', '623C35', .87);
material('hair', 'Dark espresso hair', '392826', .9);
material('hairB', 'Tobacco brown hair', '5C3B30', .9);
material('frame', 'Blackened frames', '1B1919', .52, .18);
material('glass', 'Smoked black lenses', '111419', .22, .12);
material('gleam', 'Soft lens glint', '687277', .35);
material('plinth', 'Terracotta coated plinth', '9C726A', .79);
material('rubber', 'Graphite gaskets', '26323D', .86);
material('body', 'Blue green enamel', '638387', .56, .16);
material('panel', 'Deep enamel', '3F6469', .6, .12);
material('metal', 'Galvanised steel', '93AEAE', .43, .47);
material('edge', 'Rolled steel highlights', 'BBCBC6', .4, .42);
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
  bpy.ops.object.modifier_apply({modifier:mod.name});
}
function block(name, at, size, key, round, rx = 0, ry = 0) {
  bpy.ops.mesh.primitive_cube_add({size:1, location:at});
  const ob = active(name);
  ob.scale = size;
  bpy.ops.object.transform_apply({location:false, rotation:false, scale:true});
  ob.rotation_euler = [rx, ry, 0];
  bevel(ob, round);
  return seal(ob, key);
}
function plate(name, outline, thickness, key, round = .009) {
  // The outline is listed counterclockwise seen from the front (-Y).
  const n = outline.length;
  const v = [...outline, ...outline.map(([x,y,z]) => [x,y+thickness,z])];
  const f = [Array.from({length:n},(_,i)=>i), Array.from({length:n},(_,i)=>2*n-1-i)];
  for (let i=0;i<n;i++) { const j=(i+1)%n; f.push([j,i,n+i,n+j]); }
  const ob = mesh(name,v,f,key);
  bevel(ob, round, 2);
  return ob;
}
const mix = (a,b,t) => a+(b-a)*t;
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
function sample(rows, z) {
  let j=0;
  while (j<rows.length-2 && z>rows[j+1][0]) j++;
  const p=rows[j], q=rows[j+1], t=(z-p[0])/(q[0]-p[0]);
  const a=rows[Math.max(0,j-1)], b=rows[Math.min(rows.length-1,j+2)];
  return p.slice(1).map((v,k)=>{
    const i=k+1, d=q[0]-p[0];
    const l=(q[i]-a[i])*d/(q[0]-a[0]), r=(b[i]-p[i])*d/(b[0]-p[0]);
    return mix(v,q[i],t*t*(3-2*t)) + t*(1-t)*(l*(1-t)-r*t);
  });
}
const gauss = (x,z,cx,cz,w,h) => Math.exp(-(((x-cx)/w)**2 + ((z-cz)/h)**2));

function face(x, h, tall, skin, blush, lip, hair) {
  const y=.18;
  const rows = tall ? [
    [-.246,.014,.019,.018],[-.229,.133,.101,-.025],[-.179,.206,.156,-.020],
    [-.109,.234,.182,-.008],[-.017,.218,.181,0],[.064,.204,.176,.004],
    [.137,.193,.174,.008],[.211,.169,.153,.019],[.26,.125,.119,.020],
    [.284,.066,.073,.025],[.292,.014,.022,.025],
  ] : [
    [-.231,.012,.019,-.016],[-.211,.134,.121,-.032],[-.166,.228,.167,-.016],
    [-.098,.257,.190,-.006],[-.020,.246,.185,0],[.066,.223,.173,.005],
    [.129,.218,.171,.009],[.193,.194,.154,.016],[.231,.147,.117,.022],
    [.253,.079,.073,.024],[.260,.011,.02,.024],
  ];
  const exponent=tall?.80:.75;
  const nose=tall?.012:-.009;
  const expression = u => -.119 - (tall?1.85:2.4)*(u-nose)**2 + (tall?-.085:.105)*(u-nose);
  function relief(u,d,z) {
    if(d>=0) return d;
    const bump = (cx,cz,w,hh) => gauss(u,z,cx,cz,w,hh);
    const cheek = tall?.154:.158;
    return d - Math.min(1,(-d/.13)**2) * (
      .033*bump(cheek,-.065,.067,.071) + .039*bump(-cheek,-.064,.069,.074)
      + .039*bump(0,-.176,.145,.05) + .026*bump(0,-.100,.099,.077)
      + (tall?.097:.118)*bump(nose,-.024,tall?.052:.066,.041)
      + .040*bump(nose,.031,.034,.080)
      + .026*bump(.099,.084,.068,.033) + .026*bump(-.099,.082,.066,.036)
      - .016*bump(.105,.033,.064,.033) - .016*bump(-.105,.032,.062,.035)
      - .022*bump(nose,expression(u),.115,.012)
    );
  }
  const end=rows.length-1;
  const rings = Array.from({length:49},(_,i)=>{
    const z=mix(rows[0][0], rows[end][0], i/48);
    const [w,d,back]=sample(rows,z);
    return [h+z,x,y+back,w,d];
  });
  loft('Sculpted jowls and brow',rings,64,skin,exponent,(u,d,z)=>relief(u,d,z-h));
  const surface = (u,z,offset=0) => {
    const [w,d,back]=sample(rows,z);
    const depth=-d * Math.max(0,1-Math.min(1,Math.abs(u/w))**(2/exponent))**(exponent/2);
    return [x+u,y+back+relief(u,depth,z)-offset,h+z];
  };
  const stroke = (name, controls, radii, mat, out=.003) => tube(name,controls.map(([u,z])=>surface(u,z,out)),radii,mat);
  for (const s of [-1,1]) {
    const ear=tall?.207:.235;
    ball('Ear', [x+s*ear,y+.014,h-.01],[.061,.042,.080],skin,s*.27);
    ball('Concha',[x+s*(ear+.025),y-.022,h-.01],[.028,.012,.045],blush,s*.31);
    ball('Tragus',[x+s*(ear+.004),y-.032,h-.019],[.019,.012,.029],skin,s*.22,16);
    ball('Stubble at temple',[x+s*(ear-.012),y+.056,h+.078],[.034,.047,tall?.051:.067],hair,s*.27);
    const lensX=s*(tall?.077:.088), tz=tall?.060:.052;
    const anchor = surface(lensX,tz,.019);
    const lensW=tall?.054:.061;
    ball('Black spectacle rim',anchor,[lensW,.015,.035],'frame',s*-.22,28);
    ball('Smoked lens',[anchor[0],anchor[1]-.010,anchor[2]],[lensW*.86,.010,.027],'glass',s*-.22,24);
    const g=s*.012;
    tube('Lens edge glint',[[anchor[0]+g-.014,anchor[1]-.018,anchor[2]+.013],
      [anchor[0]+g,anchor[1]-.020,anchor[2]+.017],[anchor[0]+g+.010,anchor[1]-.018,anchor[2]+.016]], [.001,.0025,.001],'gleam',8);
    tube('Spectacle temple',[surface(s*.132,tz,.015),surface(s*.172,tz+.012,.014),
      [x+s*(ear-.008),y-.082,h+.050],[x+s*(ear+.009),y-.017,h+.041]],.008,'frame',8);
    stroke('Heavy scowling eyebrow',[[s*.033,tz+.038],[s*.061,tz+.058],
      [s*.095,tz+.075],[s*.124,tz+.079],[s*.151,tz+.073]], [.005,.013,.015,.010,.002],hair,.008);
    stroke('Nostril',[[nose+s*.020,-.048],[nose+s*.035,-.053],[nose+s*.048,-.047]], [.003,.009,.002],'crease',.002);
    stroke('Nasolabial fold',[[nose+s*.079,-.083],[nose+s*.105,-.111],
      [nose+s*.120,-.148],[nose+s*.116,-.162]],[.002,.004,.004,.001],blush,.001);
  }
  stroke('Eyeglass bridge',[[-.036,.059],[-.015,.070],[.010,.071],[.036,.060]],.007,'frame',.013);
  const mouth=Array.from({length:13},(_,i)=>{const u=nose+(i-6)*(tall?.016:.017); return [u,expression(u)];});
  stroke('Downturned mouth',mouth,mouth.map((_,i)=>.003+.006*Math.sin(PI*i/12)),'crease',.004);
  const lower=mouth.slice(2,-2).map(([u,z])=>[u,z-.015]);
  stroke('Lower lip',lower,lower.map((_,i)=>.002+.009*Math.sin(PI*i/8)),lip,.004);
  stroke('Pinched glabella',[[-.019,.142],[-.011,.119],[-.007,.099]],[.0015,.003,.0015],blush,.001);
  stroke('Pinched glabella',[[.029,.143],[.023,.117],[.016,.098]],[.0015,.0025,.001],blush,.001);
  if(!tall) stroke('Furrow across the brow',[[-.096,.161],[-.051,.17],[-.014,.164],[.038,.17],[.083,.163]],
    [.001,.0025,.0025,.0025,.001],blush,.001);
}

function vendor(x,h,tall) {
  const coat=tall?'slate':'navy', lap=tall?'lapB':'lapA', skin=tall?'skinB':'skinA';
  const blush=tall?'blushB':'blushA', tie=tall?'tieB':'tieA';
  const lift=tall?.056:0;
  const A=(u,y,z)=>[x+u,y,z+lift];
  const P=(label,coords,m,th=.025,r=.008) => {
    const p=coords.map(([u,y,z])=>A(u,y,z));
    let area=0;
    for(let i=0;i<p.length;i++) {const q=p[(i+1)%p.length];area+=p[i][0]*q[2]-q[0]*p[i][2];}
    return plate(label,area<0?p.reverse():p,th,m,r);
  };
  const rows=[[.493,.526,.282,.138],[.512,.526,.302,.15],[.645,.520,.319,.159],
    [.86,.503,.334,.150],[1.05,.493,.356,.141],[1.18,.478,.382,.127],
    [1.26,.366,.422,.218],[1.42,.252,.478,.237],[1.57,.248,.489,.215],
    [1.66,.251,.455,.194],[1.72,.252,.328,.162],[1.762,.229,.148,.130],
    [1.778,.228,.078,.095]];
  loft('Heavy overcoat',Array.from({length:41},(_,i)=>{
    const z=mix(rows[0][0],rows[rows.length-1][0],i/40);
    const [y,w,d]=sample(rows,z);
    return [z+lift,x,y,w*(tall?.99:1.055),d];
  }),48,coat,.70);
  ball('Neck', [x,.206,h-.257],[.163,.147,.175],skin);
  P('Shirt front',[[-.20,.002,1.685],[.19,.003,1.685],[.109,-.001,1.422],
    [-.006,-.019,1.34],[-.10,-.006,1.46]],'shirt',.043);
  const d=tall?.025:-.020;
  P('Silk tie blade',[[d-.036,-.038,1.625],[d+.033,-.035,1.625],[d+.065,-.028,1.432],
    [d-.008,-.046,1.351],[d-.043,-.032,1.425]],tie,.022);
  P('Silk tie knot',[[d-.043,-.054,1.655],[d+.038,-.050,1.655],[d+.026,-.069,1.604],
    [d-.017,-.071,1.602]],tie,.024);
  for (const s of [-1,1]) {
    const l=s===-1;
    P('Layered notched lapel',[[s*.335,.054,1.704],[s*.188,.016,1.740],[s*.135,-.020,1.628],
      [s*.020,-.027,l?1.337:1.398],[s*.154,-.013,l?1.426:1.455],
      [s*.338,.032,1.574],[s*.243,.019,1.581],[s*.273,.036,1.615]],lap,.037);
    P('Folded ivory collar',[[s*.154,.001,1.728],[s*.045,-.039,1.686],[s*.019,-.055,1.650],
      [s*.091,-.037,1.554],[s*.153,-.020,1.623],[s*.190,.007,1.684]],'ivory',.028);
    const bend = tall && !l;
    const hand = bend ? [s*.380,-.151,1.537] : [s*.313,-.142,1.264];
    // One continuous sleeve from shoulder to wrist, with a fuller section over the bicep.
    const sleeve = [[0,.270,.253,1.567,.120],[1,.389,.262,1.535,.166],
      [2,.488,.242,1.465,.149],[3,.513,.181,1.372,.128],
      [4,.483,.089,bend?1.382:1.293,.113],[5,bend?.432:.423,.018,bend?1.443:1.263,.099],
      [6,Math.abs(hand[0])+.026,-.084,hand[2]-.008,.077]];
    const section = Array.from({length:25},(_,i)=>sample(sleeve,i/4));
    tube('Draped overcoat sleeve',section.map(([u,y,z])=>A(s*u,y,z)),section.map(r=>r[3]),coat,20,.91);
    ball('Wool cuff',A(hand[0]+s*.025,-.083,hand[2]-.004),[.090,.056,.078],lap,s*.19);
    ball('Shirt cuff',A(hand[0]+s*.013,-.113,hand[2]),[.073,.033,.059],'ivory',s*.13);
    ball('Palm',A(...hand),[.083,.061,bend?.069:.056],skin,s*.25);
    if (bend) {
      const can=A(hand[0]-s*.053,hand[1]-.056,hand[2]-.025);
      const tilt=-.40;
      const along=t=>[can[0]+t*Math.sin(tilt),can[1],can[2]+t*Math.cos(tilt)];
      const band=(name,t,r,depth,key)=>{ cylinder(name,along(t),r,depth,key,false,24).rotation_euler[1]=tilt; };
      band('Sample canister',0,.050,.126,'sample');
      band('Canister foot',-.060,.052,.016,'welt');
      band('Crimped cap',.063,.049,.019,'ivory');
      band('Cap seal',.051,.050,.010,'tieA');
    }
    ball('Folded thumb',A(hand[0]-s*.056,hand[1]-.033,hand[2]+.027),[.041,.039,.032],skin,-s*.47,16);
    for(let j=0;j<4;j++) {
      const dx=(j-1.5)*.032;
      ball('Curled knuckle',A(hand[0]+dx-(bend?s*.035:0),hand[1]-.053-(bend?.030:0),
        hand[2]+(bend?.010:0)-.011*Math.abs(j-1.3)),[.023,.040,bend?.036:.027],skin,s*.12,16);
    }
    const foot = s*(s===1 && tall ? .188 : .159);
    loft('Trouser leg',[[.083,x+foot,.551,.093,.089],[.108,x+foot,.552,.109,.104],
      [.271,x+foot*.94,.556,.114,.116],[.448,x+foot*.93,.534,.128,.131],
      [.650,x+foot*.90,.525,.133,.134]],24,'trousers',.73);
    block('Leather sole',[x+foot,.503,.024],[.236,.313,.048],'welt',.019);
    ball('Rounded boot',[x+foot,.494,.069],[.113,.151,.050],'boots',s*.02);
    ball('Boot instep',[x+foot,.555,.104],[.101,.090,.073],'boots');
  }
  if (!tall) {
    P('Chest welt',[[.26,.013,1.411],[.42,.053,1.439],[.42,.047,1.414],[.26,.009,1.387]],'welt',.019,.004);
  } else {
    P('Folded breast pocket linen',[[.258,.020,1.403],[.282,.022,1.444],[.319,.026,1.436],
      [.344,.031,1.456],[.365,.044,1.429],[.368,.038,1.419]],'shirt',.014,.004);
    P('Breast pocket welt',[[.25,.011,1.413],[.398,.044,1.438],[.40,.041,1.414],[.25,.012,1.386]],lap,.027,.004);
  }
  for(const s of [-1,1]) for(const z of [1.245,1.365]) {
    cylinder('Horn button',A(s*.129,z<1.3?.10:.010,z),.030,.019,'welt',true,20);
    const y=z<1.3?.088:-.002;
    tube('Button thread',[A(s*.129-.008,y,z+.005),A(s*.129,y-.001,z),A(s*.129+.008,y,z-.005)],.0025,lap,8);
  }
  face(x,h,tall,skin,blush,tall?'lipB':'lipA',tall?'hairB':'hair');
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

const vendors = [batch('Vendors | Bronze',()=>vendor(-.69,1.92,false)),
                batch('Vendors | Peach',()=>vendor(.69,2.00,true))];
const ventilation = batch('Twin-stack roof ventilation',vent);
C.scene.display.shading.color_type = 'MATERIAL';
C.scene.display.shading.show_cavity = true;
C.scene.display.shading.cavity_type = 'BOTH';
C.view_layer.update();
return {
  vendors: await ba.export.glb({path:'vendors.glb',objects:vendors}),
  vent: await ba.export.glb({path:'vent.glb',objects:[ventilation]}),
};
