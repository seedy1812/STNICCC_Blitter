IS_SNA = 0
IS_NEX = 1-IS_SNA


; altetnative shading
ULA_PALETTE=0

; enable drawing to back buffer so no tearing
ULA_BACKBUFFER = 1

; 1 = ULA , 0 = Mode2 ( 256 col )
ULA_GRAPHICS = 0

; if 1 and using layer2 will not change the palette
NO_PAL_UPDATE = 0

; halve the x and y coordinates
HALF_HEIGHT  = 0
HALF_WIDTH  = 0


; whan using Layer 2 we can do 320 wide and also flip the XY 
if (ULA_GRAPHICS == 0)
LAYER_2_320 = 0
ROTATE = 0
else
; no 320 wide mode with ULA
LAYER_2_320 = 0
ROTATE = 0
endif

TURBO_ACTIVE = 1  ; KS3+ 

CLS_COLOURS = 0   ; layer 2 each 64 lines will be cleared to a different colour

FB_DIFFERENT = 1  ; 1 = each screen has its own memory  0 = they share same memory - good for debugging

FILL_PATTERN = 0  ; if set then in leyer 2 ( not ddma ) lpdirx is used in stead of dma

DMA_QUICK = 1

DDMA = 1           ; if set layer 2 will use new zxnDDMA / blitter

TRIPPLE_BUFFER = 1  ; adds a 3rd screen , does not wait for vbl

;  wire framed does not use new ddma 
if (DDMA == 1 ) && (ULA_GRAPHICS == 0)
POLY_FILLED  = 1
else
;0 = wire frame , 1 = filled
POLY_FILLED  = 1
endif
