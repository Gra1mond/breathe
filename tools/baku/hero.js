import { ball, block, loft, material, mesh, plate, tube } from './rooftop.js';

export function hero() {
  for (const [key, name, hex, rough] of [
    ['suit','Blue-grey wool','BCCAD0',.86], ['seam','Wool facing','8EA4B0',.86],
    ['silk','Silver silk','E0E6E6',.56], ['blue','Blue poplin','55A8CD',.82],
    ['ink','Ink leather','29364C',.57], ['peach','Warm peach','EDAA85',.77],
    ['skinShade','Skin shade','CB846C',.82], ['mouth','Smile shadow','693E43',.85],
    ['white','Warm white','FFF3E1',.72], ['iris','Petrol iris','408089',.45],
    ['bob','Espresso hair','2D2831',.84],
  ]) material(key,name,hex,rough);
  const front = (name,pts,key,depth=.016) => {
    const area=pts.reduce((a,[x,,z],i)=>{
      const [nx,,nz]=pts[(i+1)%pts.length];
      return a+x*nz-nx*z;
    },0);
    return plate(name,area<0?pts.reverse():pts,depth,key,.006);
  };
  for (const s of [-1,1]) {
    const x=s*.152;
    block('Leather outsole',[x,-.054,.024],[.225,.32,.048],'ink',.019);
    ball('Rounded loafer',[x,-.061,.076],[.109,.15,.062],'ink',s*.12,20);
    loft('Tapered wool trouser',[[.096,x,.024,.092,.091],[.14,x,.024,.107,.106],
      [.31,x*.94,.028,.118,.131],[.49,x*.86,.039,.136,.150],[.62,x*.75,.047,.147,.15]],24,'suit',.76);
    tube('Pressed trouser crease',[[x,-.079,.146],[x*.96,-.103,.305],
      [x*.90,-.109,.44]],[.002,.004,.002],'silk',6);
  }
  loft('Waistband',[[.49,0,.039,.252,.146],[.56,0,.051,.268,.165],
    [.65,0,.045,.259,.163],[.66,0,.045,.245,.155]],32,'suit',.76);
  loft('Tailored jacket',[[.425,0,.059,.243,.146],[.44,0,.048,.274,.162],
    [.59,0,.042,.272,.179],[.77,0,.042,.296,.193],[.94,0,.051,.316,.173],
    [1.04,0,.058,.293,.15],[1.10,0,.052,.164,.123]],36,'suit',.72);
  ball('Neck',[0,.037,1.094],[.101,.088,.120],'peach');
  front('Shirt bib',[[-.17,-.099,1.055],[-.125,-.145,.85],[0,-.159,.65],
    [.114,-.151,.839],[.16,-.105,1.053],[0,-.107,1.091]],'blue',.036);
  for (const s of [-1,1]) {
    const lapel=[[s*.018,-.155,.667],[s*.167,-.132,.795],[s*.220,-.113,.960],
      [s*.159,-.097,1.072],[s*.096,-.119,1.067],[s*.102,-.138,.958]];
    front('Rolled jacket lapel',lapel,'seam',.040);
    const collar=[[s*.021,-.159,.981],[s*.112,-.146,.901],
      [s*.139,-.113,1.039],[s*.065,-.119,1.079]];
    front('Folded blue collar',collar,'blue',.025);
    const sleeve=[[s*.235,.044,1.012],[s*.306,.042,.974],[s*.353,.030,.907],
      [s*.373,-.007,.816],[s*.362,-.059,.728],[s*.330,-.100,.659]];
    tube('Continuous jacket sleeve',sleeve,[.091,.107,.102,.092,.076,.061],'suit',20,.91);
    tube('Blue cuff',[[s*.334,-.096,.666],[s*.325,-.113,.642]],
      [.060,.053],'blue',20,.91);
    ball('Palm',[s*.320,-.128,.607],[.057,.047,.069],'peach',s*.18,20);
    ball('Thumb',[s*.284,-.153,.619],[.025,.029,.035],'peach',-s*.45,16);
    for(let i=0;i<4;i++) ball('Curled finger',[s*(.292+i*.017),-.154,.58+Math.abs(i-1)*.006],
      [.013,.022,.027],'peach',s*.05,12);
    for (let i=0;i<2;i++) ball('Jacket button',[s*(.341+i*.006),-.143+i*.014,.68+i*.018],
      [.008,.006,.008],'ink',0,12);
  }
  front('Large silk tie blade',[[-.059,-.174,.943],[-.108,-.174,.755],[-.016,-.177,.649],
    [.106,-.173,.752],[.045,-.174,.938]],'silk',.030);
  front('Silk tie knot',[[-.056,-.154,1.013],[-.037,-.176,.932],[.036,-.175,.932],
    [.058,-.153,1.009],[0,-.157,1.026]],'silk',.044);
  for (const s of [-1,1]) {
    ball('Ear',[s*.227,.018,1.331],[.043,.039,.064],'peach',s*.19,16);
    ball('Ear hollow',[s*.245,-.014,1.334],[.019,.010,.031],'skinShade',s*.21,12);
  }
  loft('Cheeks and jaw',[[1.108,0,.004,.045,.050],[1.126,0,.005,.094,.088],
    [1.164,0,.002,.149,.127],[1.214,0,.009,.196,.152],[1.271,0,.014,.229,.177],
    [1.336,0,.018,.238,.187],[1.405,0,.023,.218,.174],[1.469,0,.032,.202,.165],
    [1.516,0,.042,.176,.145],[1.553,0,.057,.133,.116],[1.58,0,.060,.066,.071]],48,'peach',.83);
  ball('Rounded nose',[.020,-.161,1.358],[.068,.047,.044],'peach',-.15,22);
  for(const s of [-1,1]) {
    ball('Eye white',[s*.062,-.150,1.423],[.049,.028,.044],'white',s*.15,20);
    ball('Iris',[s*.062+.009,-.175,1.417],[.020,.009,.023],'iris',0,16);
    ball('Pupil',[s*.062+.010,-.182,1.417],[.011,.005,.014],'ink',0,16);
    ball('Catchlight',[s*.062+.004,-.186,1.426],[.005,.002,.005],'white',0,12);
    tube('Tilted eyebrow',[[s*.027,-.136,1.488],[s*.052,-.139,1.485],
      [s*.078,-.131,1.474],[s*.101,-.115,1.459]],[.005,.012,.010,.003],'bob',8);
  }
  tube('Smile corners',[[-.138,-.125,1.298],[-.103,-.153,1.275],[-.046,-.169,1.268],
    [.024,-.172,1.267],[.095,-.156,1.276],[.137,-.126,1.292]],
    [.003,.013,.016,.015,.010,.002],'mouth',12);
  tube('Single line of teeth',[[-.105,-.155,1.280],[-.053,-.180,1.276],
    [.021,-.185,1.275],[.076,-.171,1.279],[.105,-.150,1.286]],
    [.001,.008,.008,.006,.001],'white',10);
  // One shell wraps the nape and temples; its hairline opens across the forehead.
  const v=[], f=[], steps=48, rings=12;
  for(let j=0;j<=rings;j++) for(let i=0;i<steps;i++) {
    const a=i*2*Math.PI/steps, fringe=Math.max(0,Math.cos(a+.17));
    const bottom=1.255+.326*fringe**4+(1-fringe)*.004*Math.sin(9*a);
    const u=j/rings, z=bottom+(1.615-bottom)*u;
    const r=Math.sqrt(Math.max(.003,1-((z-1.365)/.251)**2));
    v.push([.256*r*Math.sin(a),.037-.223*r*Math.cos(a),z]);
    if(j){const p=(j-1)*steps+i,q=(j-1)*steps+(i+1)%steps; f.push([p,q,q+steps,p+steps]);}
  }
  f.push(Array.from({length:steps},(_,i)=> (rings*steps+i)));
  // The rolled edge turns inward, under the hair, so the nape is closed.
  for(let i=0;i<steps;i++) {
    const [x,y,z]=v[i]; v.push([x*.90,.037+(y-.037)*.88,z+.009]);
    const k=(rings+1)*steps,n=(i+1)%steps; f.push([i,k+i,k+n,n]);
  }
  f.push(Array.from({length:steps},(_,i)=> (rings+2)*steps-1-i));
  mesh('Shaped bob with rolled edge',v,f,'bob',true);
}
