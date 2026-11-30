;in: DE - x0,y0; HL - x1,y1 
LineDraw:
if HALF_HEIGHT
	srl h
	srl d
endif
if HALF_WIDTH
	srl l
	srl e
endif

if ROTATE == 1
	ld a,d
    ld d,e
    ld e,a

	ld a,h
    ld h,l
    ld l,a
endif  

	ld a,(_colour)
	ld iyh,a

	ld	a,h
	sub	d
	jr	nc,.setdy

    // flip coords so always going down

    ex de,hl

	neg
.setdy:	
    ld	h,a	; abs dy


	ld	a,l
	sub	e
	jp	c,.goingleft
.setdx:	
    ld	l,a	

    push af ; save if going left or right

	ld a,d
	and %11000000
if LAYER_2_320 == 0
	cp %11000000
	jr nz,.ok
	pop af
	ret
.ok:
endif

	set_screen_page_a_ex

    pop af


    cp	h	; cp dx and dy
    jr c,.loop2_pre

	srl	a	; a = max(dx , dy)/ 2	;
	ld	c,l	; loop by max abs(dx , dy)
	inc	c


.loop1
    push de
	ex af,af'

	ld a, %00111111
	and d
	ld d,a

	ld a, iyh
	ld (de) , a
.no_draw1:

	ex af,af'
    pop de

	sub	h
	jr	nc,.next1
	add	a,l

	inc	d

	ex af,af'

	ld a,63
	and d
	jr nz,.same_page1
if LAYER_2_320 == 0
	xor d
	cp %11000000
	ret z
endif
	inc_screen_page_ex
;	set_screen_page_a_ex
.same_page1
	ex af,af'

.next1:	
	inc	e


	dec	c
	jr	nz,.loop1
	ret


 .loop2_pre:
	ld	l,h	; swap dx and dy
	ld	h,a

	srl	a	; a = max(dx , dy)/ 2	;
	ld	c,l	; loop by max abs(dx , dy)
	inc	c

 .loop2:
    push de
	ex af,af'

	ld a, %00111111
	and d
	ld d,a  

	ld a, iyh
	ld (de) , a
.no_draw2:

	ex af,af'
    pop de

	sub	h
	jr	nc,.next2
	add	a,l

	inc	e           ; inc d means  move down the screen

.next2:	
	inc	d
	
	ex af,af'

	ld a,63
	and d
	jr nz,.same_page2
if LAYER_2_320 == 0
	xor d
	cp %11000000
	ret z
endif
	inc_screen_page_ex
.same_page2
	ex af,af'

	dec	c
	jr	nz,.loop2
	ret

.goingleft

;/////////////////////////////////
	neg

    ld	l,a	
	
    cp	h	; cp dx and dy
	push af
	jr	nc,.noswap_x
	ld	l,h	; swap dx and dy
	ld	h,a
.noswap_x:	

	srl	a	; a = max(dx , dy)/ 2	;
	ld	c,l	; loop by max abs(dx , dy)
	inc	c


	ld a,d
	and %11000000
if LAYER_2_320 == 0
	cp %11000000
	jr nz,.not11
	pop af
	ret
.not11:
	endif

	set_screen_page_a_ex

    pop af
    
    // are we going left or right
    jr nc,.preloop4


.loop3
    push de
	ex af,af'

	ld a, %00111111
	and d
	ld d,a

	ld a,iyh
	ld (de) , a
.no_draw3:

	ex af,af'
    pop de

	sub	h
	jr	nc,.next3
	add	a,l

	dec	e
.next3:	
	inc	d

	ex af,af'

	ld a,63
	and d
	jr nz,.same_page3
if LAYER_2_320 == 0
	xor d
	cp %11000000
	ret z
endif
	inc_screen_page_ex
.same_page3
	ex af,af'

	dec	c
	jr	nz,.loop3
	ret

.preloop4:
 .loop4:
    push de
	ex af,af'

	ld a, %00111111
	and d
	ld d,a  

	ld a, iyh
	ld (de) , a
.no_draw4:

	ex af,af'
    pop de

	sub	h
	jr	nc,.next4
	add	a,l

	inc	d           ; inc d means  move down the screen

	ex af,af'

	ld a,63
	and d
	jr nz,.same_page4
if LAYER_2_320 == 0
	xor d
	cp %11000000
	ret z
endif
	inc_screen_page_ex
.same_page4
	ex af,af'

.next4:	
	dec	e


	dec	c
	jr	nz,.loop4
	ret
