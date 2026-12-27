import Foundation
import CoreGraphics
import PackingLibrary
func scan(_ es:[(CGFloat,CGFloat,CGFloat,CGFloat)], gray:CGFloat = 0.2, fold: NotebookFold = .plain, crossed:Bool=false)->CGImage {
 let k:CGFloat=3.6, s=Notebook.sheet
 let c=CGContext(data:nil,width:Int(s.width*k),height:Int(s.height*k),bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
 c.setFillColor(gray:0.95,alpha:1); c.fill(CGRect(x:0,y:0,width:c.width,height:c.height)); c.scaleBy(x:k,y:k)
 Notebook.draw(fold,in:c); c.setStrokeColor(gray:gray,alpha:1); c.setLineWidth(1.3)
 let fy=Notebook.part.height-46
 for e in es { c.strokeEllipse(in:CGRect(x:Notebook.part.width/2+e.0-e.2,y:s.height-(fy+e.1)-e.3,width:2*e.2,height:2*e.3)) }
 return c.makeImage()!
}
func t(_ n:String,_ es:[(CGFloat,CGFloat,CGFloat,CGFloat)],_ g:CGFloat=0.2){ let r=Notebook.read(scan(es,gray:g)); print(n, r.count, r.first{ $0.page==1 }.map{ $0.circled.map(\.title)} ?? []) }
t("normal paragon r16",[(39,0,16,16)])
t("r20",[(39,0,20,20)]); t("r22",[(39,0,22,22)]); t("r11.5",[(39,0,11.5,11.5)]); t("r10",[(39,0,10,10)])
t("icon+label",[(39,7,18,22)]); t("icon+label wide",[(39,8,20,24)])
t("both mail+paragon one ring",[(57.5,0,38,18)])
t("off centre 5",[(44,0,16,16)]); t("pencil .7",[(39,0,16,16)],0.7)
t("circle around code",[(0,0,22,22)])
