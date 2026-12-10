import Foundation
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import simd

struct Sample: Decodable { let seq: Int; let t: Double; let q, angles, gyro: [Double] }
struct Face { let points: [SIMD3<Double>]; let color: SIMD3<Double> }
let args = CommandLine.arguments
guard args.count == 3 else { print("Usage: render-demo <sensor-samples.json> <frame-directory>"); exit(1) }
let samples = try JSONDecoder().decode([Sample].self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
guard samples.count > 1 else { fatalError("Not enough samples") }
let dest = URL(fileURLWithPath: args[2], isDirectory: true)
try FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)
let width = 1280, height = 720, fps = 24
let start = samples[0].t, duration = samples.last!.t-start
let D = 180.0 / Double.pi
let base = simd_quatd(ix:samples[0].q[0],iy:samples[0].q[1],iz:samples[0].q[2],r:samples[0].q[3])
let colors: [CGColor] = [CGColor(red:0.44,green:0.72,blue:1,alpha:1),CGColor(red:1,green:0.69,blue:0.38,alpha:1),CGColor(red:0.47,green:0.88,blue:0.69,alpha:1)]
func rgb(_ r:Double,_ g:Double,_ b:Double) -> CGColor { CGColor(red:r,green:g,blue:b,alpha:1) }
let bg=rgb(0.059,0.075,0.10),panel=rgb(0.10,0.13,0.17),muted=rgb(0.56,0.64,0.73),white=rgb(0.91,0.94,0.98),line=rgb(0.18,0.23,0.30)
var faces=[Face]()
func ell(_ center:SIMD3<Double>,_ radii:SIMD3<Double>,_ color:SIMD3<Double>,_ n:Int=28,_ m:Int=18) {
 func p(_ i:Int,_ j:Int)->SIMD3<Double>{
 let t=Double.pi*Double(i)/Double(m),a=2*Double.pi*Double(j)/Double(n)
 return center + radii * SIMD3(sin(t)*cos(a),sin(t)*sin(a),cos(t))
 }
 for i in 0..<m { for j in 0..<n {faces.append(Face(points:[p(i,j),p(i+1,j),p(i+1,j+1),p(i,j+1)],color:color))}}
}
let skin=SIMD3(0.76,0.54,0.42),hair=SIMD3(0.22,0.16,0.13),ear=SIMD3(0.71,0.45,0.36),bud=SIMD3(0.94,0.96,0.99)
ell(SIMD3(0,-0.08,-1.00),SIMD3(0.34,0.35,0.48),skin)
ell(SIMD3(0,-0.03,0.08),SIMD3(0.68,0.67,0.98),skin,42,30)
for side in [-1.0,1.0]{
 ell(SIMD3(side*0.67,-0.02,-0.02),SIMD3(0.16,0.14,0.28),ear)
 ell(SIMD3(side*0.76,0.06,0.01),SIMD3(0.10,0.12,0.11),bud)
 ell(SIMD3(side*0.77,0.11,-0.16),SIMD3(0.044,0.053,0.19),bud)
 ell(SIMD3(side*0.81,0.14,0.03),SIMD3(0.014,0.018,0.035),SIMD3(0.12,0.14,0.16),16,10)
 ell(SIMD3(side*0.26,0.59,0.22),SIMD3(0.14,0.061,0.077),SIMD3(0.92,0.91,0.85))
 ell(SIMD3(side*0.26,0.64,0.22),SIMD3(0.045,0.026,0.052),SIMD3(0.18,0.11,0.08))
 ell(SIMD3(side*0.26,0.60,0.38),SIMD3(0.14,0.035,0.023),hair)
}
ell(SIMD3(0,0.65,0.02),SIMD3(0.10,0.15,0.22),skin)
ell(SIMD3(0,0.73,-0.13),SIMD3(0.14,0.16,0.10),skin)
ell(SIMD3(0,0.55,-0.43),SIMD3(0.20,0.07,0.035),SIMD3(0.56,0.25,0.22))
func rect(_ c: CGContext,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ color:CGColor,_ radius:Double=12){
 c.setFillColor(color);c.addPath(CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:radius,cornerHeight:radius,transform:nil));c.fillPath()
}
func text(_ s:String,_ x:Double,_ y:Double,_ size:Double,_ color:CGColor,_ bold:Bool=false){
 let a:[NSAttributedString.Key:Any]=[.font:bold ? NSFont.boldSystemFont(ofSize:size):NSFont.systemFont(ofSize:size),.foregroundColor:NSColor(cgColor:color) ?? NSColor.white]
 (s as NSString).draw(at:CGPoint(x:x,y:y),withAttributes:a)
}
func stroke(_ c:CGContext,_ points:[CGPoint],_ color:CGColor,_ w:Double=1){
 guard let first=points.first else{return};c.beginPath();c.move(to:first);for p in points.dropFirst(){c.addLine(to:p)};c.setStrokeColor(color);c.setLineWidth(w);c.strokePath()
}
func wrap(_ a:Double)->Double{var v=a;while v>180{v-=360};while v < -180{v+=360};return v}
let values=samples.map{ s in (0..<3).map{i in wrap((s.angles[i]-samples[0].angles[i])*D)} }
let frameCount=Int(duration*Double(fps))+1
var current=0
for f in 0..<frameCount {
 autoreleasepool {
 let t=Double(f)/Double(fps)
 while current+1<samples.count && samples[current+1].t-start<=t{current+=1}
 let s=samples[current],v=values[current]
 let q=base.inverse * simd_quatd(ix:s.q[0],iy:s.q[1],iz:s.q[2],r:s.q[3])
 let pose=simd_quatd(ix:-q.imag.x,iy:q.imag.y,iz:q.imag.z,r:q.real)
 guard let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else {fatalError("context")}
 c.translateBy(x:0,y:CGFloat(height));c.scaleBy(x:1,y:-1)
 let ns=NSGraphicsContext(cgContext:c,flipped:true);NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=ns
 c.setFillColor(bg);c.fill(CGRect(x:0,y:0,width:width,height:height))
 text("AirPods Motion Lab",32,24,34,white,true);text("AirPods Pro (2nd gen)  ·  Real recorded sensor data  ·  1× replay",34,72,17,muted)
 rect(c,963,30,283,35,rgb(0.10,0.22,0.18),18);text("●  SENSOR SESSION REPLAY",981,38,15,colors[2],true)
 let recentStart=samples[current].t-2
 var first=current;while first>0 && samples[first-1].t>=recentStart{first-=1}
 let hz=current>first ? Double(current-first)/(s.t-samples[first].t):0
 let metrics=[("YAW",String(format:"%+.1f°",v[0])),("PITCH",String(format:"%+.1f°",v[1])),("ROLL",String(format:"%+.1f°",v[2])),("SAMPLE RATE",hz>0 ? String(format:"%.1f Hz",hz):"—")]
 for i in 0..<4 {let x=32+Double(i)*308;rect(c,x,110,292,91,panel);text(metrics[i].0,x+16,122,13,muted,true);text(metrics[i].1,x+16,143,30,i<3 ? colors[i]:white,true)}
 rect(c,32,217,603,431,panel);rect(c,649,217,599,431,panel)
 text("3D HEAD ORIENTATION",52,235,16,white,true);text("Measured rotation · original avatar",52,261,13,muted)
 let az=0.35,el=0.10
 func camera(_ p:SIMD3<Double>)->SIMD3<Double>{let y=p.y*cos(az)-p.x*sin(az);return SIMD3(p.x*cos(az)+p.y*sin(az),p.z*cos(el)-y*sin(el),y*cos(el)+p.z*sin(el))}
 func project(_ p:SIMD3<Double>)->CGPoint{let scale=135.0*5/(5-p.z*0.5);return CGPoint(x:333+p.x*scale,y:440-p.y*scale)}
 c.saveGState();c.clip(to:CGRect(x:52,y:285,width:563,height:343));for i in -4...4 {let k=Double(i)*0.38;stroke(c,[project(camera(SIMD3(k,-1.5,-1.55))),project(camera(SIMD3(k,1.5,-1.55)))],line);stroke(c,[project(camera(SIMD3(-1.5,k,-1.55))),project(camera(SIMD3(1.5,k,-1.55)))],line)}
 var sorted=[(depth:Double,pts:[CGPoint],col:CGColor)]()
 sorted.reserveCapacity(faces.count)
 for face in faces {
 let points=face.points.map{camera(pose.act($0))}
 let n=simd_cross(points[1]-points[0],points[2]-points[0]);let l=simd_length(n);if l<1e-9{continue}
 var normal=n/l;if normal.z<0{normal = -normal}
 let light=0.48+0.65*max(0,simd_dot(normal,SIMD3(-0.42,0.66,0.62)))
 let col=face.color*light
 sorted.append((points.reduce(0){$0+$1.z}/Double(points.count),points.map(project),rgb(min(1,col.x),min(1,col.y),min(1,col.z))))
 }
 sorted.sort{$0.depth<$1.depth}
 for item in sorted {c.beginPath();c.addLines(between:item.pts);c.closePath();c.setFillColor(item.col);c.setStrokeColor(item.col);c.setLineWidth(0.65);c.drawPath(using:.fillStroke)}
 let a=project(camera(pose.act(SIMD3(0,0.94,-0.38)))),b=project(camera(pose.act(SIMD3(0,1.61,-0.38))))
 stroke(c,[a,b],colors[0],3);c.setFillColor(colors[0]);c.fillEllipse(in:CGRect(x:b.x-4,y:b.y-4,width:8,height:8));text("FORWARD",b.x+9,b.y-9,12,colors[0],true)
 c.restoreGState();text("ANGLE HISTORY",669,235,16,white,true);text("Last 8 seconds · degrees relative to initial reading",669,261,13,muted)
 let chartX=710.0,chartY=304.0,chartW=512.0,chartH=295.0,limit=90.0
 for i in -2...2 {let value=Double(i)*45,y=chartY+chartH*(1-value/limit)/2;stroke(c,[CGPoint(x:chartX,y:y),CGPoint(x:chartX+chartW,y:y)],line);text(String(format:"%.0f°",value),666,y-8,12,muted)}
 let windowStart=t-8.0
 var j=current;while j>0 && samples[j-1].t-start>=windowStart{j-=1}
 for axis in 0..<3 {var pts=[CGPoint]();for k in j...current {let x=chartX+(samples[k].t-start-windowStart)/8*chartW,y=chartY+chartH*(1-values[k][axis]/limit)/2;pts.append(CGPoint(x:x,y:max(chartY,min(chartY+chartH,y))))};stroke(c,pts,colors[axis],2)}
 text(String(format:"%05.2f / %.2f s",t,duration),34,669,15,muted,true)
 rect(c,210,680,1010,6,line,3);rect(c,210,680,1010*t/duration,6,colors[0],3)
 NSGraphicsContext.restoreGraphicsState()
 let url=dest.appendingPathComponent(String(format:"%04d.png",f))
 guard let image=c.makeImage(),let out=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil) else{fatalError("frame")}
 CGImageDestinationAddImage(out,image,nil);CGImageDestinationFinalize(out)
 if f%120==0{print("Frame \(f)/\(frameCount)")}
 }
}
print("Rendered \(frameCount) frames at \(fps) fps from \(samples.count) recorded samples.")
