// Dock tile plugin (same mechanism the Calendar app uses to show today's date).
// The Dock loads this bundle for the app's Dock item and keeps it alive even while the app is not a
// foreground app. The resident app broadcasts its state as distributed notifications; we redraw.
#import <AppKit/AppKit.h>

static NSString *const kPrefix = @"io.github.mikey-cai.unplugged";

@interface UnpluggedTilePlugin : NSObject <NSDockTilePlugIn>
@property (strong) NSDockTile *tile;
@end

@implementation UnpluggedTilePlugin
- (void)show:(BOOL)bluetooth {
    NSBundle *b = [NSBundle bundleForClass:[self class]];
    NSImage *img = [[NSImage alloc] initWithContentsOfFile:[b pathForImageResource:(bluetooth ? @"State_bt" : @"State_wired")]];
    if (!img || !self.tile) return;
    NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, self.tile.size.width, self.tile.size.height)];
    iv.image = img;
    iv.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.tile.contentView = iv;
    [self.tile display];
}

- (void)setDockTile:(NSDockTile *)dockTile {
    NSDistributedNotificationCenter *dnc = [NSDistributedNotificationCenter defaultCenter];
    [dnc removeObserver:self];
    self.tile = dockTile;
    if (!dockTile) return;
    [dnc addObserver:self selector:@selector(onBT:) name:[kPrefix stringByAppendingString:@".state.bt"]
              object:nil suspensionBehavior:NSNotificationSuspensionBehaviorDeliverImmediately];
    [dnc addObserver:self selector:@selector(onWired:) name:[kPrefix stringByAppendingString:@".state.wired"]
              object:nil suspensionBehavior:NSNotificationSuspensionBehaviorDeliverImmediately];
    // Ask the resident app for the current state (it may have been running before the Dock loaded us).
    [dnc postNotificationName:[kPrefix stringByAppendingString:@".query"] object:nil userInfo:nil deliverImmediately:YES];
}

- (void)onBT:(NSNotification *)n { dispatch_async(dispatch_get_main_queue(), ^{ [self show:YES]; }); }
- (void)onWired:(NSNotification *)n { dispatch_async(dispatch_get_main_queue(), ^{ [self show:NO]; }); }
@end
