import { ball, block, cylinder, loft, material, mesh, plate, tube } from './rooftop.js';

for (const [key,name,hex,rough,metal] of [
  ['skySage','Faded blue-green render','6F8F8A',.94,0], ['skyRose','Faded pink render','A78081',.94,0],
  ['skyClay','Faded buff render','A79886',.94,0], ['skyGlazing','Muted distant glazing','728993',.92,0],
  ['screen','Smoked petrol display glass','263e48',.43,0], ['tire','Soft graphite rubber','333743',.90,0],
  ['carEnamel','Dusty coral coach paint','AD6358',.52,.04], ['tailLamp','Soft red tail lens','CE6D55',.42,0],
  ['uiInk','Indigo trim','29364C',.76,0], ['cream','Canvas ivory','FFF2D9',.88,0],
  ['mint','Seafoam enamel','8BE1CE',.56,.12], ['coral','Oxide coral paint','C76E5F',.70,0],
  ['teal','Deep petrol paint','27585D',.68,.08], ['bluegray','Blue-grey enamel','8EA4B0',.60,.08],
  ['pale','Warm zinc','E0E6E6',.53,.17], ['cedar','Warm composite decking','CAAB91',.83,0],
  ['shopBody','Ochre storefront enamel','C69456',.72,0],
  ['shopCrown','Pale gold sign enamel','E9C893',.68,0],
  ['shopTrim','Dark ochre storefront trim','996546',.76,0],
  ['brick2','Sunlit clay','E9A288',.93,0],
  ['limestone','Warm sandstone','F5D1A3',.90,0], ['shadow','Plum facade recess','805664',.90,0],
  ['pane','Petrol window glass','5F9BAA',.55,.10], ['paneLit','Amber window glass','E1B379',.60,0],
  ['glint','Painted blue reflections','A9CFD0',.72,0], ['clayDark','Clay in shadow','BF6A61',.92,0],
  ['foliage','Dusty jade leaves','588D72',.88,0], ['foliageLight','Sunlit jade leaves','8CB885',.88,0],
  ['film','Sea-glass pouch film','8CD9D1',.31,0], ['seal','Deep aqua welded tape','288D91',.53,0],
  ['gusset','Aqua fold tint','5EBABD',.56,0], ['filmLight','Soft film reflection','D9FFF3',.45,0],
  ['zip','Butter-yellow resealable strip','F4CE70',.51,0],
  ['roseWall','Pink stucco','EF988D',.91,0], ['roseStone','Peach plaster bands','FAC3A7',.92,0],
  ['roseRecess','Terracotta stucco shadow','C76366',.94,0], ['roseDeck','Warm mauve rooftop','D68986',.92,0],
  ['mintWall','Seafoam stucco','94C7B5',.91,0], ['mintStone','Pale sage stone','C3DFC0',.92,0],
  ['mintRecess','Deep sage stucco shadow','639D94',.94,0], ['mintDeck','Dusty blue rooftop','83A9AF',.92,0],
  ['goldWall','Apricot stucco','ECA678',.91,0], ['goldStone','Peach stonework','F8BD8D',.92,0],
  ['goldRecess','Baked clay stucco shadow','C9755F',.94,0], ['goldDeck','Warm amber rooftop','E4A287',.92,0],
]) material(key,name,hex,rough,metal);

const B = block;
const beam=(name,a,b,w,key)=>tube(name,[a,b],w/Math.SQRT2,key,4);

export function register() {
  B('Rubber foot',[0,0,.012],[.398,.366,.024],'uiInk',.009);
  B('Till',[0,0,.065],[.41,.375,.094],'teal',.016);
  B('Inset drawer',[0,-.188,.065],[.364,.012,.064],'uiInk',.005);
  B('Drawer front',[0,-.196,.065],[.35,.012,.052],'bluegray',.005);
  B('Pull',[0,-.21,.066],[.118,.023,.016],'shopCrown',.005);
  B('Waist trim',[0,0,.117],[.41,.375,.016],'shopCrown',.007);
  B('Motor housing',[0,.081,.19],[.393,.205,.157],'cream',.027);
  B('Sloping keyboard',[0,-.072,.152],[.388,.232,.078],'cream',.012,.29);
  B('Key well',[0,-.078,.192],[.35,.18,.014],'screen',.006,.29);
  for(let row=0;row<3;row++) for(let col=0;col<7;col++) {
    const key=col===6?'coral':col===0?'mint':'cream';
    B('Key',[(col-3)*.047,-.134+row*.055,.191+row*.0165],[.038,.041,.023],key,.005,.29,0,1);
  }
  B('Display bezel',[0,.063,.287],[.377,.144,.105],'teal',.02);
  B('Brass frame',[0,-.011,.287],[.316,.012,.077],'shopCrown',.005);
  B('Readout',[0,-.019,.287],[.3,.008,.063],'screen',.003);
  B('Receipt slot',[-.09,.077,.341],[.14,.033,.009],'uiInk',.004);
  B('Paper',[-.09,.081,.373],[.115,.004,.067],'cream',0,-.14);
  for(let i=0;i<3;i++) B('Print',[-.096,.076+i*.0014,.367+i*.01],[.074,.002,.003],'bluegray',0);
}

export function fittings() {
  cylinder('Boot',[0,0,.017],.086,.034,'uiInk');
  cylinder('Foot band',[0,0,.037],.084,.008,'shopCrown');
  cylinder('Collar',[0,0,.471],.049,.029,'uiInk');
  cylinder('Regulator',[0,0,.505],.032,.05,'shopBody',false,8);
  cylinder('Stem',[0,0,.536],.012,.028,'bluegray');
  cylinder('Handwheel',[0,0,.554],.053,.019,'coral',false,12);
  cylinder('Nut',[0,0,.566],.014,.009,'pale',false,6);
  cylinder('Port',[0,-.041,.507],.023,.043,'shopCrown',true,8);
  cylinder('Socket',[0,-.064,.507],.014,.005,'uiInk',true,12);
  tube('Hose',[[.018,0,.505],[.059,0,.503],[.083,-.03,.473],[.087,-.048,.403],[.072,-.07,.31],[.045,-.076,.218]],.009,'uiInk');
  cylinder('Clamp',[0,0,.208],.086,.022,'bluegray');
  B('Catch',[.042,-.075,.208],[.031,.021,.036],'uiInk',.004);
}

export function kiosk(part) {
  const profile=[[-.98,3.04],[-.70,3.025],[-.38,2.978],[-.06,2.898],[.26,2.787],[.63,2.64]];
  if(part==='hem') {
    for(let i=0;i<10;i++) {
      const x=(i-4.5)*.34,key=i%2?'cream':'coral';
      B('Hanging canvas stripe',[x,0,-.045],[.339,.028,.093],key,.011);
      ball('Soft scallop',[x,0,-.084],[.169,.017,.059],key,0,12);
    }
    return;
  }
  B('Counter cabinet',[0,-.04,.475],[3.15,.73,.95],'teal',.048);
  B('Recessed toe kick',[0,-.05,.095],[3.19,.78,.19],'uiInk',.022);
  B('Ivory rounded counter',[0,-.05,1.13],[3.28,.82,.14],'cream',.049);
  B('Inspection tray',[.93,-.079,1.216],[.57,.48,.034],'bluegray',.014);
  B('Tray inset',[.93,-.079,1.236],[.49,.40,.021],'uiInk',.008);
  for (const x of [.78,.86,.94,1.02,1.10])
    B('Pressed tray ridge',[x,-.079,1.249],[.025,.34,.008],'teal',.003);
  B('Pressure reader case',[1.30,.025,1.271],[.19,.25,.15],'teal',.025,.17);
  B('Pressure reader face',[1.30,-.101,1.297],[.132,.022,.065],'screen',.009);
  B('Pressure reader indicator',[1.30,-.115,1.297],[.081,.011,.015],'mint',.004);
  B('Enamel edge under worktop',[0,-.047,1.015],[3.17,.80,.064],'coral',.022);
  B('Recessed sign panel',[0,-.428,.62],[2.50,.052,.355],'uiInk',.015,0,0,1);
  for(const s of [-1,1]) {
    B('Counter corner rail',[s*1.466,-.405,.518],[.115,.072,.84],'bluegray',.023);
    B('Side return',[s*1.518,.49,.467],[.134,.994,.934],'teal',.031);
    B('Back upright',[s*1.52,.945,1.55],[.135,.143,3.10],'uiInk',.026);
    B('Canopy side tube',[s*1.52,.24,2.76],[.085,1.47,.073],'uiInk',.022,.234);
    beam('Canopy brace',[s*1.52,.945,2.34],[s*1.52,.55,2.79],.084,'bluegray');
  }
  B('Rear counter wall',[0,.91,.47],[3.15,.14,.94],'teal',.026);
  B('Canopy front roll',[0,-.63,2.627],[3.40,.080,.058],'uiInk',.024);
  for(let i=0;i<10;i++) {
    const l=-1.70+i*.34,r=l+.337,v=[],f=[];
    for(const [y,z] of profile) v.push([l,-y,z],[r,-y,z],[l,-y,z-.027],[r,-y,z-.027]);
    for(let j=0;j<profile.length-1;j++) {
      const k=4*j;
      f.push([k,k+4,k+5,k+1],[k+2,k+3,k+7,k+6],[k,k+2,k+6,k+4],[k+1,k+5,k+7,k+3]);
    }
    const e=v.length-4;
    f.push([0,1,3,2],[e,e+2,e+3,e+1]);
    mesh('Continuous canopy stripe',v,f,i%2?'cream':'coral');
  }
}

export function shopFacade() {
  const ring=(name,profile,key)=>loft(name,profile.map(([z,r])=>[z,0,0,r,r]),36,key);
  ring('Recessed plinth',[[0,.86],[.10,.86]],'uiInk');
  ring('Header',[[2.045,1.068],[2.15,1.08],[2.36,1.10]],'shopBody');
  // A continuous U-shaped section leaves the front open all the way to the back wall.
  const verts=[], faces=[], steps=36, n=steps+3;
  for(const [z,r] of [[.10,.962],[2.045,1.068]]) {
    const cut=Math.asin(.674/r);
    for(let i=0;i<=steps;i++) {
      const t=cut+(2*Math.PI-2*cut)*i/steps;
      verts.push([r*Math.sin(t),-r*Math.cos(t),z]);
    }
    verts.push([-.674,.18,z],[.674,.18,z]);
  }
  for(let i=0;i<n;i++) {
    const j=(i+1)%n;
    faces.push([i,j,j+n,i+n]);
  }
  faces.push(Array.from({length:n},(_,i)=>n-1-i),Array.from({length:n},(_,i)=>n+i));
  mesh('Open service bay',verts,faces,'shopBody');
  B('Lined rear wall',[0,.138,1.075],[1.34,.056,1.95],'teal',.012);
  B('Floor',[0,-.595,.13],[1.49,1.47,.07],'bluegray',.012,0,0,1);
  B('Ceiling',[0,-.49,2.035],[1.35,1.30,.05],'uiInk',0);
  for(const x of [-.657,.657]) {
    B('Interior panel',[x,-.426,1.075],[.039,1.15,1.93],'teal',0);
    for(const z of [1.32,1.64,1.93]) B('Shelf cleat',[x*.952,-.268,z],[.058,.624,.038],'bluegray',.005,0,0,1);
  }
  ring('Lower ochre skirt',[[.085,.857],[.145,.885]],'shopTrim');
  ring('Lower crown rim',[[2.35,1.26],[2.39,1.30]],'shopTrim');
  ring('Round sign crown',[[2.385,1.25],[2.41,1.28],[2.78,1.28],[2.805,1.25]],'shopCrown');
  ring('Upper crown rim',[[2.80,1.30],[2.84,1.26]],'shopTrim');
  for(const x of [-.69,.69]) {
    B('Enamel jamb',[x,-.905,1.06],[.11,.61,2.0],'cream',.027);
    B('Shadow reveal',[x*.925,-1.128,1.06],[.045,.16,1.90],'uiInk',.009);
    for(const z of [.23,1.18,1.97]) B('Screw',[x,-1.214,z],[.032,.015,.032],'shopTrim',.007);
  }
  B('Transom',[0,-.96,2.065],[1.48,.53,.105],'cream',.018);
  B('Inner lintel',[0,-1.125,2.0],[1.29,.17,.052],'uiInk',.009);
  B('Threshold',[0,-1.27,.083],[1.49,.18,.16],'uiInk',.012,0,0,1);
  B('Woven mat',[0,-.54,.171],[.66,.68,.012],'uiInk',0);
  for(const y of [.24,.27,.81,.84]) B('Mat stripe',[0,-y,.178],[.63,.012,.003],'cream',0);
  for(const x of [-.50,.50]) {
    B('Stock cabinet',[x,-.69,.63],[.337,1.19,.94],'teal',.012,0,0,1);
    B('Ivory counter',[x,-1.079,1.11],[.405,.59,.068],'cream',.012,0,0,1);
    B('Brass lip',[x,-1.375,1.11],[.36,.008,.019],'shopTrim',0);
    for(const z of [.365,.64,.915]) {
      B('Drawer rim',[x,-1.293,z],[.294,.024,.249],'uiInk',0);
      B('Drawer',[x,-1.31,z],[.273,.024,.227],'bluegray',.009,0,0,1);
      B('Index frame',[x,-1.325,z+.038],[.14,.014,.062],'shopTrim',0);
      B('Paper label',[x,-1.334,z+.038],[.114,.006,.04],'cream',0);
      B('Pull',[x,-1.34,z-.038],[.118,.04,.025],'uiInk',0);
    }
  }
  B('Blank crown plaque',[0,-1.18,2.60],[1.48,.28,.24],'cream',.022);
}

export function bridge() {
  B('Rounded chassis',[0,0,-.125],[1.80,3.68,.204],'teal',.046);
  for(let n=0;n<12;n++) {
    const y=(n-5.5)*3.68/12;
    B('Replaceable ribbed tread',[0,y,-.029],[1.57,.285,.058],n%2?'cedar':'cream',.013);
    B('Grip groove',[0,y+.055,-.003],[1.48,.011,.006],'cedar',.002);
    if(n===0 || n===11)
      B('Threshold marker',[0,y,-.002],[1.37,.041,.013],'mint',.005);
  }
  for(const s of [-1,1]) {
    B('Rolled side stringer',[s*.852,0,-.025],[.096,3.66,.089],'mint',.023);
    B('Recessed travel channel',[s*.80,0,-.145],[.205,3.51,.10],'uiInk',.021);
    for(const y of [-1.67,-.84,0,.84,1.67]) cylinder('Recessed fastener',[s*.849,y,.020],.016,.005,'bluegray',false,8);
  }
  for (const y of [-1.79,1.79]) B('Chamfered landing nose',[0,y,-.043],[1.72,.098,.074],'coral',.024);
}

export function bag(fill = 1) {
  // Each state has the same mouth and bottom seam; only the film between them expands.
  const rows = [
    [0,.104,.009,0], [.010,.132,.012,0], [.025,.146,.015,.23], [.062,.149,.014,.69],
    [.125,.150,.012,1], [.180,.150,.011,.86], [.218,.148,.010,.46],
    [.239,.146,.010,.11], [.249,.146,.009,0],
  ].map(([z,w,d,volume])=>[z,0,0,w+volume*.029*fill,d+volume*.089*fill]);
  const height = .249;
  const profile = (x,d,z)=>{
    const edge = Math.min(1, Math.abs(x)/.16);
    const fold = Math.sin(78*x+z*38) + .42*Math.sin(143*x-z*58);
    const envelope=Math.sin(Math.PI*z/height);
    return d*(1+(.12+.19*edge)*(1-fill*.79)*fold*envelope)
      + .0035*(1-fill)*Math.sin(51*x+z*24)*envelope;
  };
  const body = loft('Soft welded film',rows,48,'film',.62,profile);
  const mat = body.data.materials[0];
  mat.diffuse_color[3]=.58;
  mat.node_tree.nodes.get('Principled BSDF').inputs.get('Alpha').default_value=.58;
  mat.surface_render_method='BLENDED';
  B('Reinforced mouth',[0,0,.249],[.311,.028,.021],'seal',.007);
  B('Yellow press seal',[0,-.016,.250],[.287,.007,.009],'zip',.003);
  for(const s of [-1,1]) {
    tube('Folded side seam',rows.slice(1).map(([z,x,,w,d])=>
      [x+s*w*.976,profile(s*w*.976,-d*.31,z),z]),.0032,'seal',8);
    const fold = rows.slice(2,7).map(([z,x,,w,d])=>
      [x+s*w*.82,profile(s*w*.82,-d*.68,z)-.001,z]);
    tube('Gusset crease',fold,[.0008,.0022,.0028,.002,.0008],'gusset',8);
  }
  tube('Lower welded seam',[[-.13,-.012,.012],[-.087,-.016,.007],[0,-.017,.006],
    [.087,-.016,.007],[.13,-.012,.012]],.0035,'seal',8);
  const highlight = rows.slice(3,7).map(([z,,,w,d],i)=>{
    const x=-w*[.53,.49,.32,.16][i];
    return [x,profile(x,-d*[.86,.92,.97,.99][i],z)-.0025,z];
  });
  tube('Soft curved film reflection',highlight,[.001,.0045,.004,.001],'filmLight',8,.60);
}

// Top plane z = 0; entrance and +Z-facing facade in Godot are on the -Y side here.
export function house() {
  const stone='goldStone';
  B('Rounded stucco walls',[0,0,-9.05],[6.30,4.68,17.04],'goldWall',.19,0,0,3);
  B('Rusticated base',[0,0,-16.33],[6.40,4.78,2.55],stone,.10);
  B('Stone footing',[0,0,-17.68],[6.49,4.89,.26],'limestone',.055);
  B('Plum cornice shadow',[0,0,-.66],[6.44,4.84,.22],'shadow',.06);
  B('Oversize sandstone cornice',[0,0,-.409],[6.75,5.10,.42],'limestone',.13,0,0,3);
  B('Petrol drip edge',[0,0,-.224],[6.66,5.02,.089],'teal',.028);
  B('Rounded roof membrane',[0,0,-.099],[6.60,5,.198],'goldDeck',.055);
  for(const s of [-1,1]) {
    B('Seamed roof brush strip',[s*2.11,0,-.005],[.036,4.65,.010],'brick2',.003);
    B('Side roof coping',[s*3.19,0,.068],[.20,4.86,.136],'limestone',.035);
  }
  B('Rear roof coping',[0,2.394,.068],[6.46,.19,.136],'limestone',.035);
  B('Front coping left of landing',[-2.45,-2.394,.068],[1.50,.19,.136],'limestone',.035);
  B('Front coping right of landing',[1.65,-2.394,.068],[3.10,.19,.136],'limestone',.035);
  // One-segment chamfers for repeated facade profiles; rounder edges at hand scale only.
  const trim=(name,at,size,key)=>B(name,at,size,key,Math.min(.011,...size.map(v=>v*.24)),0,0,1);
  const face=(name,side,u,z,w,h,d,key,offset=0,detail=trim)=>{
    if(side%2===0) return detail(name,[u,(side===0?-1:1)*(2.34+d/2+offset),z],[w,d,h],key);
    return detail(name,[(side===1?1:-1)*(3.15+d/2+offset),u,z],[d,w,h],key);
  };
  const front=(name,x,z,w,h,d,key,offset=0)=>face(name,0,x,z,w,h,d,key,offset);
  const flat=(name,at,size,key)=>B(name,at,size,key,0);
  function windowShape(name,side,u,z,w,h,out,depth,key) {
    const profile=[[-w/2,-h/2],[w/2,-h/2]];
    for(let i=0;i<=8;i++) {
      const angle=Math.PI*i/8;
      profile.push([w*.5*Math.cos(angle),h*(.14+.36*Math.sin(angle))]);
    }
    const normal=[[0,-1],[1,0],[0,1],[-1,0]][side];
    const tangent=[-normal[1],normal[0]], wall=side%2?3.15:2.34;
    const ob=plate(name,profile.map(([x,y])=>[u+x,-wall-out,z+y]),depth,key);
    ob.rotation_euler[2]=Math.atan2(tangent[1],tangent[0]);
  }
  for(let side=0;side<4;side++) {
    const width=side%2?4.68:6.30,bays=side%2?2:3;
    face('Upper frieze',side,0,-.89,width-.38,.29,.051,'goldRecess');
    for(let i=0;i<(side%2?7:9);i++) {
      const u=(i-(side%2?3:4))*(side%2?.59:.66);
      face('Oversize cornice bracket',side,u,-.751,.215,.251,.19,'limestone',.018);
    }
    for(let floor=0;floor<6;floor++) {
      const z=-1.83-floor*2.25;
      if(floor===1 || floor===4) face('Sandstone belt',side,0,z-1.04,width+.12,.145,.080,'limestone');
      for(let bay=0;bay<bays;bay++) {
        const x=(bay-(bays-1)/2)*width*.253;
        const lit=(floor+2*bay+side)%5===0, top=floor===0;
        const w=top?1.28:1.14, h=top?1.61:1.48;
        windowShape('Deep rounded arch frame',side,x,z,w,h,.108,.125,'limestone');
        windowShape('Deep plum window reveal',side,x,z-.025,w-.20,h-.235,.136,.06,'shadow');
        windowShape('Cartoon window glazing',side,x,z-.037,w-.31,h-.36,.147,.022,lit?'paneLit':'pane');
        const localX=side>=2?-x:x;
        const paneH=h-.36, paneW=w-.31;
        face('Transom',side,localX,z-.037+paneH*.14,paneW+.024,.052,.026,'teal',.144,flat);
        face('Fixed mullion',side,localX,z-.037,.044,paneH+.018,.025,'teal',.143,flat);
        face('Limestone sill',side,localX,z-h*.49,w+.07,.112,.207,'limestone',-.01,flat);
        face('Sill shadow',side,localX,z-h*.49-.078,w-.05,.045,.112,'shadow',0,flat);
        if(top) face('Arch keystone',side,localX,z+h*.47,.165,.191,.144,'limestone',0,flat);
      }
      for(const s of [-1,1]) face('Alternating corner stones',side,s*(width/2-.175),z-.59,
        floor%2?.26:.34,.32,.052,stone,0,flat);
    }
    for(const s of [-1,1]) face('Ground-floor pilaster',side,s*(width/2-.34),-16.45,
      .34,2.15,.064,'limestone',.05);
  }
  front('Street entrance stone portal',0,-16.45,1.47,2.38,.16,'limestone');
  front('Paired shop doors',0,-16.56,1.19,2.03,.11,'teal',.16);
  front('Shop door glass',0,-16.23,.99,1.16,.059,'pane',.265);
  front('Door mullion',0,-16.52,.062,1.91,.051,'cream',.32);
  front('Entrance rain hood',0,-15.17,2.28,.12,1.02,'teal');
  front('Rain hood fascia',0,-15.17,2.30,.15,.08,'mint',.99);
  for(const s of [-1,1]) {
    front('Ground-floor display frame',s*1.70,-16.42,.97,1.37,.12,'limestone',.045);
    front('Ground-floor display glass',s*1.70,-16.39,.77,1.14,.039,'pane',.155);
    front('Ground-floor apron',s*1.70,-17.31,.92,.33,.105,'clayDark',.047);
  }
  for(const x of [-2.84,2.84]) {
    cylinder('Copper downpipe',[x,-2.433,-7.77],.055,14.25,'teal',false,12);
    for(let i=0;i<6;i++) {
      const z=-1.24-i*2.52;
      B('Wall clamp',[x,-2.40,z],[.18,.13,.057],'shadow',0);
      cylinder('Socket',[x,-2.433,z],.069,.093,'bluegray',false,12);
    }
  }
  // Exterior fire escape: alternating two flights, decks and simplified guard rails.
  const x0=-1.56;
  for(let i=0;i<5;i++) {
    const z=-2.64-i*2.25;
    B('Fire-escape platform',[x0,-2.74,z],[1.46,.80,.073],'uiInk',.013);
    B('Fire-escape front rail',[x0,-3.122,z+.53],[1.49,.044,.046],'uiInk',.009);
    for(const s of [-1,1]) {
      B('Fire-escape post',[x0+s*.68,-3.122,z+.27],[.046,.046,.54],'uiInk',.008);
      beam('Bolted diagonal bracket',[x0+s*.49,-3.02,z-.037],[x0+s*.49,-2.35,z-.46],.063,'shadow');
    }
    if(i<4) {
      const s=i%2?1:-1;
      for(const y of [-2.66,-3.11]) {
        beam('Fire-stair stringer',[x0-s*.62,y,z],[x0+s*.62,y,z-2.25],.063,'uiInk');
        beam('Fire-stair banister',[x0-s*.62,y,z+.53],[x0+s*.62,y,z-1.72],.043,'uiInk');
      }
      for(let step=1;step<9;step++) trim('Fire-stair tread',[x0+s*(-.62+step*1.24/9),-2.885,z-step*2.25/9],
        [.19,.49,.039],'bluegray');
    }
  }
  B('Raised stairwell',[1.55,.58,.59],[1.64,1.52,1.18],stone,.095);
  B('Stairwell shadow band',[1.55,.58,1.137],[1.77,1.65,.126],'shadow',.032);
  B('Stairwell rounded cap',[1.55,.58,1.236],[1.87,1.76,.157],'limestone',.050);
  B('Petrol service door frame',[1.55,-.197,.533],[.836,.089,1.066],'shadow',.027);
  B('Petrol service door',[1.55,-.249,.504],[.716,.081,1.008],'teal',.030);
  B('Service door glass',[1.55,-.296,.75],[.43,.030,.243],'pane',.007);
  B('Service door highlight',[1.453,-.315,.771],[.141,.014,.138],'glint',.004);
  B('Service door brass pull',[1.805,-.307,.472],[.052,.060,.139],'limestone',.013);
  B('Low roof planter',[2.26,-1.47,.176],[1.01,.53,.352],'clayDark',.048);
  B('Planter rim',[2.26,-1.47,.319],[1.06,.59,.109],'brick2',.035);
  for(const [x,y,z,w,h] of [[1.96,-1.47,.42,.20,.21],[2.20,-1.45,.51,.23,.30],
    [2.44,-1.48,.47,.23,.25],[2.63,-1.43,.41,.14,.17]])
    ball('Rounded rooftop shrub',[x,y,z],[w,.21,h],x<2.25?'foliage':'foliageLight',.17,12);
  for(const x of [-2.15,-1.63]) {
    cylinder('Short roof pipe',[x,.93,.25],.10,.50,'teal',false,16);
    cylinder('Spun rain cap',[x,.93,.515],.15,.080,'bluegray',false,16);
  }
}

export function skyline() {
  // A low-detail block beyond the traffic tunnels. The nearest houses carry the facade detail.
  const buildings = [
    [-16,2,6,6,12,'skySage'], [-9,-3,6,7,17,'skyClay'],
    [-2,1,7,6,14,'skyRose'], [6,-3,6,6,20,'skySage'],
    [12,2,5,7,13,'skyClay'], [18,-2,5,7,16,'skyRose'],
  ];
  for (const [x,y,w,d,h,facade] of buildings) {
    B('Masonry block',[x,y,h/2],[w,d,h],facade,.06);
    B('Parapet cornice',[x,y,h],[w+.24,d+.24,.25],'bluegray',.035);
    B('Roof service room',[x+w*.15,y+.5,h+.65],[w*.32,d*.42,1.3],facade,.045);
    for (const side of [-1,1]) {
      for (let floor=3;floor<h-1;floor+=2.45) {
        for (const col of [-.29,0,.29]) {
          B('Window recess',[x+w*col,y+side*d*.5,floor],[.88,.085,1.15],'shadow',0);
          B('Window pane',[x+w*col,y+side*(d*.5+.047),floor+.035],[.71,.025,.91],'skyGlazing',0);
        }
      }
    }
  }
}

export function ledTv() {
  B('Rounded tube housing',[0,.115,0],[1.65,.53,1.015],'teal',.106,0,0,4);
  B('Rear cover',[0,.397,0],[1.24,.19,.75],'uiInk',.073,0,0,3);
  B('Ivory bezel',[0,-.139,0],[1.635,.147,.986],'cream',.07,0,0,4);
  B('Rubber gasket',[-.049,-.197,.02],[1.432,.09,.826],'uiInk',.044,0,0,4);
  B('Phosphor glass',[-.049,-.231,.02],[1.37,.056,.754],'screen',.026,0,0,3);
  for(let i=0;i<7;i++) {
    B('Speaker vent',[.729,-.215,.32-.037*i],[.091,.013,.014],'uiInk',.004);
    B('Cooling slots',[0,.499,.235-.066*i],[.94,.014,.026],'teal',.005);
  }
  for(const z of [-.072,-.225]){
    cylinder('Dial',[.726,-.234,z],.058,.061,'uiInk',true,16);
    B('Tick',[.726,-.268,z],[.013,.012,.075],'cream',.004);
  }
  B('Power LED',[.729,-.224,-.343],[.05,.02,.025],'coral',.007);
  B('Swivel neck',[0,.06,-.48],[.38,.26,.115],'uiInk',.032);
}

export function cartoonCar() {
  // +X faces traffic flow. The light centres match street_traffic.gd.
  B('Rounded coach body', [0,0,.68], [2.16,1.56,.64], 'carEnamel',.16,0,0,4);
  B('Graphite rocker panel', [0,0,.469], [2.11,1.54,.18], 'uiInk',.05);
  B('Pale rounded roof', [-.21,0,1.21], [1.32,1.27,.79], 'cream',.17,0,0,4);
  B('Front windshield', [.39,0,1.28], [.18,1.10,.44], 'pane',.07,0,-.18,3);
  B('Rear window', [-.846,0,1.30], [.075,1.00,.38], 'pane',.033);
  for (const side of [-1,1]) {
    const y=side*.665;
    B('Side door glass',[.07,y,1.32],[.55,.055,.41],'pane',.019);
    B('Rear quarter glass',[-.56,y,1.32],[.46,.055,.40],'pane',.019);
    B('Window sill',[-.22,side*.683,1.08],[1.21,.046,.048],'uiInk',.012);
    B('Door handle',[.06,side*.778,.932],[.116,.035,.038],'cream',.009);
    for(const x of [-.675,.675]) {
      cylinder('Rounded tire',[x,side*.677,.31],.31,.24,'tire',true,20);
      cylinder('Pressed hub cap',[x,side*.803,.31],.16,.024,'pale',true,16);
    }
    B('Headlamp lens',[1.071,side*.52,.92],[.059,.22,.123],'cream',.022);
    B('Rear lamp lens',[-1.077,side*.51,.85],[.043,.21,.115],'tailLamp',.018);
  }
  B('Front bumper',[1.061,0,.515],[.126,1.39,.133],'bluegray',.036);
  B('Rear bumper',[-1.061,0,.515],[.126,1.39,.133],'bluegray',.036);
  B('Front grille',[1.076,0,.744],[.047,.72,.16],'uiInk',.018);
}

export function screenPedestal() {
  B('Weighted rubber foot',[0,.03,.044],[.60,.45,.088],'uiInk',.036);
  B('Rounded folded base',[0,.03,.098],[.53,.39,.083],'teal',.028);
  B('Enamel upright',[0,.08,.54],[.177,.191,.914],'teal',.025);
  B('Inset front seam',[0,-.015,.53],[.095,.019,.743],'bluegray',.007);
  B('Screen mount collar',[0,.081,.955],[.268,.252,.098],'uiInk',.033);
}
