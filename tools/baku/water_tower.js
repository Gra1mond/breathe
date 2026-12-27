// Baku 0.7.5. Run from the repository root in a fresh session.
import { batch, block, cylinder, loft, material, tube } from './rooftop.js';
material('wood','Cedar boards','A56543',.85);
material('wood2','Weathered boards','B77C56',.8);
material('iron','Painted steel','394552',.56,.25);
material('cap','Oxidised roof','54807D',.65,.18);
for (const obj of Array.from(D.objects)) D.objects.remove(obj,{do_unlink:true});
const tank = batch('Rooftop cistern',()=>{
  for (const x of [-.88,.88]) for (const y of [-.88,.88]) {
    block('Steel post',[x,y,1.05],[.13,.13,2.1],'iron',.016);
    tube('Cross brace',[[x,y,.15],[-x,y,1.97]],.045,'iron',6);
    tube('Cross brace',[[x,y,.15],[x,-y,1.97]],.045,'iron',6);
  }
  cylinder('Platform',[0,0,2.05],1.53,.18,'iron');
  cylinder('Barrel',[0,0,3.55],1.35,2.85,'wood');
  for(let i=0;i<32;i++){
    const a=i*Math.PI/16;
    const board=block('Stave',[1.35*Math.cos(a),1.35*Math.sin(a),3.55],[.045,.255,2.84],i%3?'wood':'wood2',.008);
    board.rotation_euler[2]=a;
  }
  for(const z of [2.28,2.61,3.54,4.52,4.86]) cylinder('Hoop',[0,0,z],1.40,.065,'iron');
  loft('Conical lid',[[4.94,0,0,1.59,1.59],[5.04,0,0,1.59,1.59],[5.78,0,0,.1,.1]],32,'cap');
  for(const x of [-.24,.24]) block('Ladder',[x,-1.47,3.54],[.055,.055,2.96],'iron',.007);
  for(let i=0;i<10;i++) block('Rung',[0,-1.47,2.29+.28*i],[.52,.055,.05],'iron',.007);
});
return await ba.export.glb({path:'game/models/water_tower.glb',objects:[tank]});
