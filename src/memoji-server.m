#import <AppKit/AppKit.h>
#import <dlfcn.h>
#import <simd/simd.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <unistd.h>
#import <signal.h>
@interface NSObject (AVT)
+ (id)avatarWithDataRepresentation:(NSData*)d error:(NSError**)e;
- (void)setAvatar:(id)a;
- (id)avatarNode;
- (void)setOrientation:(simd_quatf)q;
- (void)setRendersContinuously:(BOOL)b;
- (id)snapshotWithSize:(CGSize)s;
@end
static NSWindow *window;
static id avatar,view;
static NSData *render(float x,float y,float z,float w){
 @autoreleasepool{
 simd_quatf q=simd_quaternion((simd_float4){x,y,z,w});
 [[avatar avatarNode] setOrientation:simd_normalize(q)];
 [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.023]];
 NSImage *im=[view snapshotWithSize:CGSizeMake(240,240)];
 if(![im isKindOfClass:NSImage.class])return nil;
 NSBitmapImageRep *rep=[NSBitmapImageRep imageRepWithData:im.TIFFRepresentation];
 return [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] retain];
 }}
static void sendall(int s,const void *p,size_t n){const char *b=p;while(n){ssize_t m=send(s,b,n,0);if(m<=0)break;b+=m;n-=m;}}
static void serve(int fd){
 while(1){int s=accept(fd,0,0);if(s<0)continue; struct timeval timeout={2,0}; setsockopt(s,SOL_SOCKET,SO_RCVTIMEO,&timeout,sizeof(timeout)); setsockopt(s,SOL_SOCKET,SO_SNDTIMEO,&timeout,sizeof(timeout)); @autoreleasepool{
 char buf[4096]={0};ssize_t n=recv(s,buf,sizeof(buf)-1,0);float x=0,y=0,z=0,w=1;
 NSData *data=nil;int code=400;
 if(n>0 && sscanf(buf,"GET /frame?x=%f&y=%f&z=%f&w=%f",&x,&y,&z,&w)==4&&isfinite(x)&&isfinite(y)&&isfinite(z)&&isfinite(w)&&x*x+y*y+z*z+w*w>.01){
 __block NSData *img=nil;dispatch_sync(dispatch_get_main_queue(),^{img=render(x,y,z,w);});data=[img autorelease];code=data?200:500;
 }else if(n>0&&strncmp(buf,"GET /health ",12)==0){data=[@"OK" dataUsingEncoding:NSUTF8StringEncoding];code=200;}
 if(!data)data=[NSData data];
 NSString *header=[NSString stringWithFormat:@"HTTP/1.1 %d %@\r\nContent-Type: %@\r\nContent-Length: %lu\r\nCache-Control: no-store\r\nAccess-Control-Allow-Origin: http://127.0.0.1:8765\r\nConnection: close\r\n\r\n",code,code==200?@"OK":@"Error",code==200&&n>0&&strncmp(buf,"GET /frame?",11)==0?@"image/png":@"text/plain",(unsigned long)data.length];
 sendall(s,header.UTF8String,strlen(header.UTF8String));sendall(s,data.bytes,data.length);close(s);
 }}
}
int main(){@autoreleasepool{
 signal(SIGPIPE,SIG_IGN);
 [NSApplication sharedApplication];[NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
 if(!dlopen("/System/Library/PrivateFrameworks/AvatarKit.framework/AvatarKit",RTLD_NOW))return 1;
 NSError *err=nil; NSData *neutral=[NSData dataWithContentsOfFile:@"/System/Library/PrivateFrameworks/AvatarKitContent.framework/Resources/memoji/editor_neutral.avt"]; NSMutableDictionary *config=[NSJSONSerialization JSONObjectWithData:neutral options:NSJSONReadingMutableContainers error:&err]; NSMutableDictionary *presets=config[@"presets"]; presets[@"audio_left"]=@"airPods"; presets[@"audio_right"]=@"airPods"; NSData *avatarData=[NSJSONSerialization dataWithJSONObject:config options:0 error:&err]; avatar=[[NSClassFromString(@"AVTAvatar") avatarWithDataRepresentation:avatarData error:&err] retain];if(!avatar){NSLog(@"%@",err);return 2;}
 window=[[NSWindow alloc] initWithContentRect:NSMakeRect(100,100,240,240) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];window.title=@"Memoji local renderer";[window setReleasedWhenClosed:NO];
 view=[[NSClassFromString(@"AVTView") alloc] initWithFrame:NSMakeRect(0,0,240,240)];[view setAvatar:avatar];[view setRendersContinuously:YES];[window setContentView:view];[window orderFrontRegardless];
 int fd=socket(AF_INET,SOCK_STREAM,0),yes=1;setsockopt(fd,SOL_SOCKET,SO_REUSEADDR,&yes,sizeof(yes));struct sockaddr_in addr={0};addr.sin_family=AF_INET;addr.sin_port=htons(8766);addr.sin_addr.s_addr=htonl(INADDR_LOOPBACK);if(bind(fd,(void*)&addr,sizeof(addr))<0||listen(fd,8)<0){perror("bind/listen");return 3;}
 dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{serve(fd);});NSLog(@"Memoji localhost renderer :8766");[NSApp run];
}}
