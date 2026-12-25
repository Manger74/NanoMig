| ramcheck: read-only report on Amiga memory and autoconfig state
	.text
start:	movem.l %d2-%d7/%a2-%a6,-(%sp)
	move.l	4.w,%a6
	move.l	%a6,%a4
	lea	dosn(%pc),%a1
	moveq	#36,%d0
	jsr	-552(%a6)
	move.l	%d0,%d7
	beq	quit
	lea	args(%pc),%a3
	| kickstart, cpu, resident hooks
	moveq	#0,%d0
	move.w	20(%a4),%d0
	move.l	%d0,(%a3)
	move.w	34(%a4),%d0
	move.l	%d0,4(%a3)
	move.w	296(%a4),%d0
	move.l	%d0,8(%a3)
	move.l	42(%a4),12(%a3)
	move.l	46(%a4),16(%a3)
	move.l	50(%a4),20(%a3)
	move.l	550(%a4),24(%a3)
	lea	f1(%pc),%a0
	bsr	print
	| memory list
	move.l	322(%a4),%a2
1:	move.l	(%a2),%d6
	beq.s	2f
	move.l	20(%a2),(%a3)
	move.l	24(%a2),4(%a3)
	moveq	#0,%d0
	move.w	14(%a2),%d0
	move.l	%d0,8(%a3)
	move.l	28(%a2),12(%a3)
	lea	f2(%pc),%a0
	bsr	print
	move.l	%d6,%a2
	bra.s	1b
2:	| configured boards
	move.l	%a4,%a6
	lea	expn(%pc),%a1
	moveq	#36,%d0
	jsr	-552(%a6)
	move.l	%d0,%d5
	beq.s	5f
	sub.l	%a2,%a2
3:	move.l	%d5,%a6
	move.l	%a2,%a0
	moveq	#-1,%d0
	moveq	#-1,%d1
	jsr	-72(%a6)
	move.l	%d0,%a2
	tst.l	%d0
	beq.s	4f
	moveq	#0,%d0
	move.b	16(%a2),%d0
	move.l	%d0,(%a3)
	moveq	#0,%d0
	move.w	20(%a2),%d0
	move.l	%d0,4(%a3)
	moveq	#0,%d0
	move.b	17(%a2),%d0
	move.l	%d0,8(%a3)
	move.l	32(%a2),12(%a3)
	move.l	36(%a2),16(%a3)
	lea	f3(%pc),%a0
	bsr	print
	bra.s	3b
4:	move.l	%d5,%a1
	move.l	%a4,%a6
	jsr	-414(%a6)
5:	| raw autoconfig space, upper nibbles of 32 words
	lea	0xe80000,%a0
	moveq	#3,%d2
	move.l	%a3,%a1
6:	moveq	#7,%d1
	moveq	#0,%d0
7:	move.w	(%a0)+,%d3
	rol.w	#4,%d3
	and.w	#15,%d3
	lsl.l	#4,%d0
	or.w	%d3,%d0
	dbra	%d1,7b
	move.l	%d0,(%a1)+
	dbra	%d2,6b
	lea	f4(%pc),%a0
	bsr	print
	| $07F80000 aliases the kickstart unless the core is in 32 bit mode
	move.l	0x07f80000,(%a3)
	move.l	0x00f80000,4(%a3)
	lea	f5(%pc),%a0
	bsr	print
	| config registers of the core on the nanoport card
	lea	0xe9c000,%a0
	cmp.w	#0x4e50,(%a0)
	bne.s	8f
	move.l	24(%a0),(%a3)
	move.l	28(%a0),4(%a3)
	lea	f6(%pc),%a0
	bsr	print
8:
	move.l	%d7,%a1
	move.l	%a4,%a6
	jsr	-414(%a6)
quit:	movem.l	(%sp)+,%d2-%d7/%a2-%a6
	moveq	#0,%d0
	rts
print:	move.l	%a6,-(%sp)
	move.l	%d2,-(%sp)
	move.l	%a0,%d1
	move.l	%a3,%d2
	move.l	%d7,%a6
	jsr	-954(%a6)
	move.l	(%sp)+,%d2
	move.l	(%sp)+,%a6
	rts
dosn:	.asciz	"dos.library"
expn:	.asciz	"expansion.library"
f1:	.asciz	"RamCheck 2\nKick %ld.%ld  CPU %04lx\nCold %08lx Cool %08lx Warm %08lx Tag %08lx\n"
f2:	.asciz	"Speicher %08lx-%08lx Attr %04lx frei %ld\n"
f3:	.asciz	"Karte Typ %02lx  %ld/%ld  Adresse %08lx Groesse %08lx\n"
f4:	.asciz	"E80000: %08lx %08lx %08lx %08lx\n"
f5:	.asciz	"32bit:  %08lx (ROM %08lx)\n"
f6:	.asciz	"Core:   %08lx %08lx\n"
	.even
args:	.space	32
	.balign 4
