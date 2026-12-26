import { ball, block, cylinder, loft, material, mesh, tube } from './rooftop.js';

for (const [key,name,hex,rough,metal] of [
  ['uiInk','Indigo trim','29364C',.76,0], ['cream','Canvas ivory','FFF2D9',.88,0],
  ['mint','Seafoam enamel','8BE1CE',.56,.12], ['coral','Oxide coral paint','DF7E71',.70,0],
  ['teal','Deep petrol paint','326369',.68,.08], ['bluegray','Blue-grey enamel','8EA4B0',.60,.08],
  ['pale','Warm zinc','E0E6E6',.53,.17], ['cedar','Warm composite decking','CAAB91',.83,0],
  ['brick','Salmon masonry','BD8175',.94,0], ['brick2','Light clay masonry','D6A18A',.93,0],
  ['limestone','Sunlit limestone','F0CCAB',.90,0], ['shadow','Facade recess','765D65',.90,0],
  ['pane','Blue window glass','608394',.55,.10], ['paneLit','Sand window glass','E2BF93',.60,0],
  ['roof','Rose roof membrane','C9A294',.95,0], ['film','Cool transparent film','ADE5EE',.28,0],
  ['seal','Heat-welded cyan film','83C7D3',.48,0],
]) material(key,name,hex,rough,metal);

const B = block;
const beam=(name,a,b,w,key)=>tube(name,[a,b],w/Math.SQRT2,key,4);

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

export function bridge() {
  B('Rounded chassis',[0,0,-.125],[1.80,3.68,.204],'teal',.046);
  for(let n=0;n<12;n++) {
    const y=(n-5.5)*3.68/12;
    B('Replaceable ribbed tread',[0,y,-.029],[1.57,.285,.058],n%2?'cedar':'cream',.013);
    B('Grip groove',[0,y+.055,-.003],[1.48,.011,.006],'cedar',.002);
  }
  for(const s of [-1,1]) {
    B('Rolled side stringer',[s*.852,0,-.025],[.096,3.66,.089],'mint',.023);
    B('Recessed travel channel',[s*.80,0,-.145],[.205,3.51,.10],'uiInk',.021);
    for(const y of [-1.67,-.84,0,.84,1.67]) cylinder('Recessed fastener',[s*.849,y,.020],.016,.005,'bluegray',false,8);
  }
  for (const y of [-1.79,1.79]) B('Chamfered landing nose',[0,y,-.043],[1.72,.098,.074],'coral',.024);
}

export function bag() {
  const body=loft('Folded air pouch',[[0,0,0,.112,.023],[.013,0,0,.153,.055],
    [.058,0,.004,.163,.077],[.138,.004,0,.167,.084],[.211,0,-.003,.158,.061],
    [.24,-.004,0,.150,.018],[.249,0,0,.151,.013]],32,'film',.58,
    (x,y,z)=>y*(1+.10*Math.sin(x*63+z*18)*Math.sin(Math.PI*z/.249)));
  const mat=body.data.materials[0];
  mat.diffuse_color[3]=.42;
  mat.node_tree.nodes.get('Principled BSDF').inputs.get('Alpha').default_value=.42;
  mat.surface_render_method='BLENDED';
  B('Heat-sealed mouth',[0,0,.248],[.310,.032,.017],'seal',.006);
  for(const s of [-1,1]) tube('Side gusset',[[s*.116,-.023,.014],[s*.149,-.039,.049],
    [s*.153,-.056,.119],[s*.148,-.046,.181],[s*.143,-.016,.242]],
    [.001,.004,.004,.003,.002],'seal',8);
  tube('Lower fused seam',[[-.126,-.027,.015],[-.084,-.034,.009],[0,-.037,.007],
    [.086,-.034,.009],[.126,-.027,.015]],.003,'seal',8);
  tube('Film highlight',[[-.123,-.059,.106],[-.109,-.075,.154],[-.084,-.073,.182]],
    [.001,.003,.001],'pale',8);
}

// Top plane z = 0; entrance and +Z-facing facade in Godot are on the -Y side here.
export function house() {
  B('Masonry carcass',[0,0,-9.05],[6.30,4.68,17.04],'brick',.045);
  B('Rusticated base',[0,0,-16.33],[6.40,4.78,2.55],'brick2',.065);
  B('Stone footing',[0,0,-17.68],[6.49,4.89,.26],'limestone',.038);
  B('Cornice shadow',[0,0,-.508],[6.41,4.80,.16],'shadow',.032);
  B('Overhanging limestone cornice',[0,0,-.362],[6.54,4.94,.24],'limestone',.051);
  B('Flat roof membrane',[0,0,-.147],[6.60,5,.294],'roof',.033);
  for(const s of [-1,1]) {
    B('Seamed roof brush strip',[s*2.11,0,-.005],[.036,4.65,.010],'brick2',.003);
    B('Side roof coping',[s*3.19,0,.068],[.20,4.86,.136],'limestone',.035);
  }
  B('Rear roof coping',[0,2.394,.068],[6.46,.19,.136],'limestone',.035);
  B('Front coping left of landing',[-2.45,-2.394,.068],[1.50,.19,.136],'limestone',.035);
  B('Front coping right of landing',[1.65,-2.394,.068],[3.10,.19,.136],'limestone',.035);
  // One-segment chamfers for repeated facade profiles; rounder edges at hand scale only.
  const trim=(name,at,size,key)=>B(name,at,size,key,.009,0,0,1);
  const front=(name,x,z,w,h,d,key,offset=0)=>trim(name,[x,-2.34-d/2-offset,z],[w,d,h],key);
  const face=(name,side,u,z,w,h,d,key,offset=0)=>{
    if(side===0) return front(name,u,z,w,h,d,key,offset);
    if(side===2) return trim(name,[u,2.34+d/2+offset,z],[w,d,h],key);
    return trim(name,[(side===1?1:-1)*(3.15+d/2+offset),u,z],[d,w,h],key);
  };
  for(let side=0;side<4;side++) {
    const width=side%2?4.68:6.30,bays=side%2?2:3;
    for(let floor=0;floor<6;floor++) {
      const z=-1.56-floor*2.32;
      if(floor<5) face('Continuous stone belt',side,0,z-.99,width+.12,.103,.061,'limestone');
      for(let bay=0;bay<bays;bay++) {
        const x=(bay-(bays-1)/2)*width*.248;
        face('Painted window surround',side,x,z,.985,1.45,.086,'limestone');
        face('Recessed sash',side,x,z,.790,1.24,.057,'uiInk',.082);
        face('Glass inset',side,x,z,.663,1.106,.031,(floor+2*bay+side)%5===0?'paneLit':'pane',.135);
        face('Sash rail',side,x,z+.049,.703,.044,.035,'cream',.164);
        face('Stone stool',side,x,z-.636,1.094,.100,.24,'limestone');
      }
      for(const s of [-1,1]) face('Corner quoin',side,s*(width/2-.173),z-.48,.235,.264,.046,'brick2');
    }
  }
  front('Street entrance stone portal',0,-16.45,1.47,2.38,.16,'limestone');
  front('Paired shop doors',0,-16.56,1.19,2.03,.11,'teal',.16);
  front('Shop door glass',0,-16.23,.99,1.16,.059,'pane',.265);
  front('Door mullion',0,-16.52,.062,1.91,.051,'cream',.32);
  front('Entrance rain hood',0,-15.17,2.28,.12,1.02,'teal');
  front('Rain hood fascia',0,-15.17,2.30,.15,.08,'mint',.99);
  // Exterior fire escape: alternating two flights, decks and simplified guard rails.
  const x0=-1.56;
  for(let i=0;i<5;i++) {
    const z=-2.19-i*2.32;
    B('Fire-escape platform',[x0,-2.74,z],[1.46,.80,.073],'uiInk',.013);
    B('Fire-escape front rail',[x0,-3.122,z+.53],[1.49,.044,.046],'uiInk',.009);
    for(const s of [-1,1]) {
      B('Fire-escape post',[x0+s*.68,-3.122,z+.27],[.046,.046,.54],'uiInk',.008);
      beam('Bolted diagonal bracket',[x0+s*.49,-3.02,z-.037],[x0+s*.49,-2.35,z-.46],.063,'shadow');
    }
    if(i<4) {
      const s=i%2?1:-1;
      for(const y of [-2.66,-3.11]) {
        beam('Fire-stair stringer',[x0-s*.62,y,z],[x0+s*.62,y,z-2.32],.063,'uiInk');
        beam('Fire-stair banister',[x0-s*.62,y,z+.53],[x0+s*.62,y,z-1.79],.043,'uiInk');
      }
      for(let step=1;step<9;step++) trim('Fire-stair tread',[x0+s*(-.62+step*1.24/9),-2.885,z-step*2.32/9],
        [.19,.49,.039],'bluegray');
    }
  }
  B('Rooftop service bulkhead',[1.52,.56,.47],[1.43,1.39,.94],'brick2',.045);
  B('Service bulkhead capping',[1.52,.56,.94],[1.54,1.51,.135],'limestone',.04);
  B('Service hatch',[1.52,-.145,.422],[.61,.067,.825],'teal',.027);
  for(let i=0;i<4;i++) B('Service hatch louvre',[1.52,-.183,.462+i*.062],[.455,.027,.026],'bluegray',.005);
  for(const x of [-2.15,-1.63]) {
    cylinder('Short roof pipe',[x,.93,.25],.10,.50,'teal',false,16);
    cylinder('Spun rain cap',[x,.93,.515],.15,.080,'bluegray',false,16);
  }
}
