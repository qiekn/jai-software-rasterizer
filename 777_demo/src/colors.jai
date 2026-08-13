// A framebuffer pixel. Field order matches the byte order in the framebuffer,
// so a Color can be blitted straight into an .RGBA8 texture.
Color :: struct {
    r, g, b: u8;
    a: u8 = 255;
}

BLACK   :: Color.{  0,   0,   0, 255};
WHITE   :: Color.{255, 255, 255, 255};
RED     :: Color.{255,   0,   0, 255};
GREEN   :: Color.{  0, 255,   0, 255};
BLUE    :: Color.{  0,   0, 255, 255};
CYAN    :: Color.{  0, 255, 255, 255};
MAGENTA :: Color.{255,   0, 255, 255};
YELLOW  :: Color.{255, 255,   0, 255};
