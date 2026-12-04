// The company box from the designer's 1862 organizer, built on "Remixed Parameterized Box V2 w/Latching Lid" by
// c_sharper, https://www.thingiverse.com/thing:4063310, licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
// One company's certificates rest on the two rails; its markers and tokens lie in the channel under them.

$fn=30;

/* [Global] */

// Render
Objects = "Both"; //  [Both, Box, Lid]

// internal compartment length(s) (mm) -- cards are 64mm long (remeasured) + 1.5 clearance
x_sizes = [64.5];   // 18Colonizers: certificates are 63 x 44 mm, + 1.5 clearance
// internal compartment width(s) (mm) -- card WIDTH direction (44mm card + clearance)
y_sizes = [45.5];
// Total height including Lid: floor 1.2 + rail 11 + 8 certs ~2.9 + ~1 clear + lid 2.2
// (test print: +0.5 for lid clearance; 3 boxes stack to 54.9, under the hex stack's 56.8)
z_size = 14.0;      // 18Colonizers: floor 1.0 + rail 6 + 9 certificates ~3.3 + 1 clear + lid 2.2 + 0.5

// S-curve scoop in each compartment (helps tokens/contents slide out)
addScurve = true;
// Scoop at BOTH end walls (the built-in engine only does one; company box wants both)
scurveBothEnds = true;
// Token-ramp height when rails are present. MUST stay below railHeight so the card
// sits flush on the rails and can still rock up. Ignored when tokenShelf is off.
rampHeight = 5;     // below the rails, as required
// Length each ramp runs from the end wall into the box. Keep short so most of the
// floor stays flat/usable; the ramp is just a scoop at each end to lift tokens out.
rampLen = 12;
internalDiameter = 1;
externalDiameter = 1;
copies = 1;

// Type of lid pattern
gPattern = "Hex"; //  [Hex, Diamond, Web, Solid, Fancy]
// Tolerance
gTol = 0.3;
// Wall Thickness
gWT = 1.0;

/* [Company Box extras] */
// Token shelf: two side rails cards rest on; tokens live in the channel between them
tokenShelf = true;
// Height of the rails = where the cards sit (leaves this much room for tokens beneath)
// 11 = the one 10mm-tall token + 1mm clearance (the other ten tokens are 5mm)
railHeight = 6;     // 18Colonizers: every disc is 5 mm tall (4 markers, share price and revenue tokens) + 1
// How far each side rail protrudes inward from the long wall (rail thickness)
railWidth = 5;
// Radius rounding the rail ENDS (short side) so the card stack rocks up when pressed
railFillet = 5;
// Card-pull scoops: U-notches cut into the end walls (between the rails) to grab cards
cardScoop = true;
// Which end walls get a scoop
scoopEnds = "Both"; // [Both, FingerEnd, BackstopEnd, None]
// Width of each scoop (across, between the rails)
scoopWidth = 28;
// How far down from the rim the scoop cuts
scoopDepth = 14;
// The least end wall left standing under a scoop, so the box stays square and the lid keeps fitting
scoopKeep = 2;
// Lid viewport: window in the lid to see the top card
viewport = true;
// Viewport opening (x = along card length, y = across width)
viewportX = 38;
viewportY = 30;
// Corner radius of the viewport opening
viewportR = 4;
// Width of the solid frame ringing the viewport (for structural integrity)
viewportFrame = 2.5;
// Viewport shift along X from center (+ moves away from the finger scoop)
viewportOffsetX = 8;

/* [Spider Web] */
WebSpacing = 10;
WebStrands = 5;
WedThickness = 1.8;
WebWedges = 12;


/* [Hidden] */
/* Private variables */

TotalZ = z_size;
LidH = 2.2;
RailThick = 1.4;
RailWidth = LidH + RailThick;

function SumList(list, start, end) = (start == end) ? 0 : list[start] + SumList(list, start+1, end);
// Box Length
TotalX = SumList(x_sizes,0,len(x_sizes)) + gWT*(len(x_sizes)+1);
// Box Width
TotalY = SumList(y_sizes,0,len(y_sizes)) + RailWidth*2 + gWT*(len(y_sizes)-1);

echo("Outer size L x W x H: ",TotalX,TotalY,TotalZ);

AdjBoxHeight = TotalZ - LidH;

 module regular_polygon(order, r=1){
 	angles=[ for (i = [0:order-1]) i*(360/order) ];
 	coords=[ for (th=angles) [r*cos(th), r*sin(th)] ];
 	polygon(coords);
 }

module circle_lattice(ipX, ipY, Spacing=10, Walls=1.2)  {
   intersection() {
      square([ipX,ipY]);
      union() {
	    for (x=[-Spacing:Spacing:ipX+Spacing]) {
           for (y=[-Spacing:Spacing:ipY+Spacing]){
	          difference()  {
			     translate([x+Spacing/2, y+Spacing/2]) circle(r=Spacing*0.75);
			     translate([x+Spacing/2, y+Spacing/2]) circle(r=(Spacing*0.75)-Walls);
		      }
           }
	    }
      }
   }
}

module diamond_lattice(ipX, ipY, DSize, WSize)  {
    lOffset = DSize + WSize;
	difference()  {
		square([ipX, ipY]);
		for (x=[0:lOffset:ipX]) {
            for (y=[0:lOffset:ipY]){
  			   translate([x, y])  regular_polygon(4, r=DSize/2);
			   translate([x+lOffset/2, y+lOffset/2]) regular_polygon(4, r=DSize/2);
		    }
        }
	}
}

module hex_lattice(ipX, ipY, DSize, WSize)  {
    lXOffset = DSize + WSize;
    lYOffset = (DSize+WSize)/cos(30) * 1.5;
	difference()  {
		square([ipX, ipY]);
		for (x=[0:lXOffset:ipX]) {
            for (y=[0:lYOffset:ipY]){
  			   translate([x, y]) rotate([0,0,30]) regular_polygon(6, r=DSize/cos(30)/2);
			   translate([x+lXOffset/2, y+lYOffset/2]) rotate([0,0,30]) regular_polygon(6, r=DSize/cos(30)/2);
		    }
        }
	}
}

module star(radius, wedges) {
	angle = 360 / wedges;
	difference() {
		circle(radius, $fn = wedges);
		for(i = [0:wedges - 1]) {
			rotate(angle / 2 + angle * i) translate([radius, 0, 0])
			    scale([0.8, 1, 1])
				    circle(radius * sin(angle / 2), $fn = 24);
		}
	}
}

module spider_web(ipWebSpacing, strands, ipThickness, wedges) {
	for(i = [0:strands - 1]) {
        difference() {
            star(ipWebSpacing * i, wedges);
            offset(r = -ipThickness) star(ipWebSpacing * i, wedges);
        }
	}
	angle = 360 / wedges;
	for(i = [0:wedges - 1]) {
		rotate(angle * i) translate([0, -ipThickness / 2, 0])
			square([ipWebSpacing * strands, ipThickness]);
	}
}


module RCube(x,y,z,ipR=4) {
    translate([-x/2,-y/2,0]) hull(){
      translate([ipR,ipR,ipR]) sphere(ipR);
      translate([x-ipR,ipR,ipR]) sphere(ipR);
      translate([ipR,y-ipR,ipR]) sphere(ipR);
      translate([x-ipR,y-ipR,ipR]) sphere(ipR);
      translate([ipR,ipR,z-ipR]) sphere(ipR);
      translate([x-ipR,ipR,z-ipR]) sphere(ipR);
      translate([ipR,y-ipR,z-ipR]) sphere(ipR);
      translate([x-ipR,y-ipR,z-ipR]) sphere(ipR);
      }
}

// 2D rounded rectangle, centered
module rrect(w,h,r) {
   offset(r=r) offset(delta=-r) square([w,h], center=true);
}

// A card-support rail: width w (Y), height h (Z), length cx (X).
// Rounded in the X-Z (length) plane so the ENDS are rounded shoulders and the
// top is flat along the middle -> the card stack rocks up when you press an end.
// Straight (flat) faces across the narrow width. Bottom sits at z=0.
module railBar(cx, w, h, r) {
   rr = min(r, h/2 - 0.2, cx/2 - 0.2);
   rotate([90,0,0])
     linear_extrude(w, center=true)
       translate([0, h/2]) rrect(cx, h, rr);
}

module cardShelf() {
  for(nX=[0:len(x_sizes)-1]) {
    for(nY=[0:len(y_sizes)-1]) {
      cx = x_sizes[nX];
      cy = y_sizes[nY];
      xOffset = SumList(x_sizes,0,nX) + gWT*(nX+1) + cx/2 - TotalX/2;
      yOffset = SumList(y_sizes,0,nY) + RailWidth + gWT*nY + cy/2 - TotalY/2;
      // two rails, one against each long wall, running the length (x).
      // Cards rest on their flat tops; tokens sit in the central channel beneath.
      translate([xOffset, yOffset, gWT])
        for (sy=[-1,1])
          translate([0, sy*(cy/2 - railWidth/2), 0])
            railBar(cx, railWidth, railHeight, railFillet);
    }
  }
}

// A U-notch cutter for the end walls: rounded-bottom vertical slot, open at the rim.
// sx = +1 (backstop / +x end) or -1 (finger / -x end).
module endScoopCut(sx) {
   r = scoopWidth/2;
   len = gWT*8;                       // through the end wall
   rimZ = AdjBoxHeight;
   // never cut below the rail top when a token shelf is present: the cards resting
   // on the rails must keep the tokens caged in the box
   dep0 = tokenShelf ? min(scoopDepth, rimZ - gWT - railHeight) : scoopDepth;
   // and never so deep that the end wall is too short to keep the box square (a scoop nearly to the floor lets the
   // walls flex, and over time the lid stops fitting)
   dep = min(dep0, rimZ - scoopKeep);
   botZ = rimZ - dep + r;             // centre of the rounded bottom
   translate([sx*TotalX/2, 0, 0])
     hull() {
       translate([0,0,botZ])     rotate([0,90,0]) cylinder(h=len, r=r, center=true);
       translate([0,0,rimZ+r+2]) rotate([0,90,0]) cylinder(h=len, r=r, center=true);
     }
}


//=======================================
// Bezier S-curve (finger/token scoop)
//=======================================
function BEZ03(u) = pow((1-u), 3);
function BEZ13(u) = 3*u*(pow((1-u),2));
function BEZ23(u) = 3*(pow(u,2))*(1-u);
function BEZ33(u) = pow(u,3);

function PointAlongBez4(p0, p1, p2, p3, u) = [
	BEZ03(u)*p0[0]+BEZ13(u)*p1[0]+BEZ23(u)*p2[0]+BEZ33(u)*p3[0],
	BEZ03(u)*p0[1]+BEZ13(u)*p1[1]+BEZ23(u)*p2[1]+BEZ33(u)*p3[1]];

module BezQuadCurve(c, focalPoint, steps, height) {
	for(step = [steps:1]) {
		linear_extrude(height = height, convexity = 10)
		polygon(
			points=[
				focalPoint,
				PointAlongBez4(c[0], c[1], c[2],c[3], step/steps),
				PointAlongBez4(c[0], c[1], c[2],c[3], (step-1)/steps)],
			paths=[[0,1,2,0]]
		);
	}
}


module lid(ipPattern = "Hex", ipTol = 0.3){
  lAdjX = TotalX;
  lAdjY = TotalY-RailWidth*2-ipTol*2;
  lAdjZ = LidH;
  CutX = lAdjX - 8;
  CutY = lAdjY - 8;
  lFingerX = 15;
  lFingerY = 16;

  difference() {
      translate([0,0,lAdjZ/2]) cube([lAdjX+0.01, lAdjY+0.01 , lAdjZ], center=true);
      translate([0,0,lAdjZ/2]) cube([CutX, CutY, lAdjZ], center = true);
      translate([TotalX/2-gWT/2,0,LidH/2])cube([gWT+0.01,TotalY-RailWidth,LidH],center=true);
      translate([TotalX/2,TotalY/2-RailWidth-1.4,-1]) RCube(18,0.8,4,0.4);
      translate([TotalX/2,-TotalY/2+RailWidth+1.4,-1]) RCube(18,0.8,4,0.4);
  }

  // The Side triangles
  difference() {
    intersection () {
      union () {
          translate([-lAdjX/2,-lAdjY/2-LidH,LidH]) rotate([0,90,0]) linear_extrude(TotalX-2) polygon([[LidH,0],[LidH,LidH],[0,LidH]], paths=[[0,1,2]]);
          translate([-lAdjX/2,lAdjY/2,LidH]) rotate([0,90,0]) linear_extrude(TotalX-2) polygon([[0,0],[LidH,0],[LidH,LidH]], paths=[[0,1,2]]);
      }
      if (ipTol>0)
         {cube([lAdjX, lAdjY + 2*LidH-0.2, lAdjZ*2], center=true);}
    }
    if (ipTol>0)
    {
        translate([TotalX/2-7,lAdjY/2+RailWidth/2+ipTol,LidH/2]) scale([1.5,1,1]) rotate([0,0,45]) cube ([2+ipTol,2+ipTol,LidH+1],center=true);
        translate([TotalX/2-7,-lAdjY/2-RailWidth/2-ipTol,LidH/2]) scale([1.5,1,1]) rotate([0,0,45]) cube ([2+ipTol,2+ipTol,LidH+1],center=true);
        translate([TotalX/2,TotalY/2-LidH/2-ipTol,0]) cube([12,LidH,LidH*2],center=true);
        translate([TotalX/2,-TotalY/2+LidH/2+ipTol,0]) cube([12,LidH,LidH*2],center=true);
    }
  }

  // Finger slot
  difference () {
      translate([-CutX/2,-lFingerY/2,0]) cube([lFingerX, lFingerY, lAdjZ]);
      translate([-CutX/2+lFingerX/2,0,20+LidH/2])sphere(20);
  }

  // pattern top, minus viewport window
  difference() {
    if (ipPattern == "Solid")
       difference (){
         translate([-CutX/2,-CutY/2,0]) cube([CutX, CutY, lAdjZ]);
         translate([-CutX/2,-lFingerY/2,0]) cube([lFingerX, lFingerY, lAdjZ]);
      }
    if (ipPattern == "Web")
       difference (){
         intersection () {
             linear_extrude(height = lAdjZ) spider_web(WebSpacing, WebStrands, WedThickness, WebWedges);
              translate([-CutX/2,-CutY/2,0]) cube([CutX, CutY, LidH*2]);
        }
         translate([-CutX/2,-lFingerY/2,0]) cube([lFingerX, lFingerY, lAdjZ]);
      }
    if (ipPattern == "Hex")
       difference (){
         translate([-CutX/2,-CutY/2,0]) linear_extrude(height = lAdjZ) hex_lattice(CutX,CutY,6,2);
         translate([-CutX/2,-lFingerY/2,0]) cube([lFingerX, lFingerY, lAdjZ]);
      }
    if (ipPattern == "Diamond")
      difference (){
        translate([-CutX/2,-CutY/2,0]) linear_extrude(height = lAdjZ) diamond_lattice(CutX,CutY,7,2);
        translate([-CutX/2,-lFingerY/2,0]) cube([lFingerX, lFingerY, lAdjZ]);
      }
    if (ipPattern == "Fancy")
      difference (){
        translate([-CutX/2,-CutY/2,0]) linear_extrude(height = lAdjZ) circle_lattice(CutX,CutY);
        translate([-CutX/2,-lFingerY/2,0]) cube([lFingerX, lFingerY, lAdjZ]);
      }
    // clear a zone in the lattice out to the frame's outer edge (real lid only)
    if (viewport && ipTol>0)
      translate([viewportOffsetX,0,-1]) linear_extrude(lAdjZ+2)
        rrect(viewportX+2*viewportFrame, viewportY+2*viewportFrame, viewportR+viewportFrame);
  }

  // solid frame ring around the viewport (structural), leaving the window open
  if (viewport && ipTol>0)
    translate([viewportOffsetX,0,0]) linear_extrude(lAdjZ)
      difference() {
        rrect(viewportX+2*viewportFrame, viewportY+2*viewportFrame, viewportR+viewportFrame);
        rrect(viewportX, viewportY, viewportR);
      }
}


module box () {
 difference() {
  union() {
    //  Main Box shell (with optional S-curve scoop per compartment)
    difference() {
      translate ([0,0,AdjBoxHeight/2]) cube([TotalX,TotalY,AdjBoxHeight], center = true);
      for(nX=[0:len(x_sizes)-1]) {
        for(nY=[0:len(y_sizes)-1]) {
           xOffset = SumList(x_sizes,0,nX) + gWT*(nX+1) + x_sizes[nX]/2 - TotalX/2;
           yOffset = SumList(y_sizes,0,nY) + RailWidth + gWT*nY + y_sizes[nY]/2 - TotalY/2;
           translate([xOffset,yOffset,gWT])
             difference () {
               RCube(x_sizes[nX], y_sizes[nY] ,AdjBoxHeight+20, internalDiameter);
               if (addScurve) {
                 cx = x_sizes[nX];
                 // A short scoop at each end: vertical face at the wall, sloping down over
                 // rampLen into the box. Height stays below railHeight; width confined to
                 // the token channel. sx = -1 => -x wall, +1 => +x wall.
                 scurveH = tokenShelf ? rampHeight : (z_size - LidH - gWT);
                 scurveW = tokenShelf ? (y_sizes[nY] - 2*railWidth) : y_sizes[nY];
                 L = min(rampLen, cx/2);
                 for (sx = scurveBothEnds ? [-1,1] : [-1])
                   translate([sx*cx/2, 0, 0])
                     scale([-sx * L/20, scurveW, scurveH/10])
                       translate([0, 0.5, 0])
                         rotate([90,0,0])
                         BezQuadCurve( [[0,10],[6,8],[0,0],[20,0]], [0,0], $fn, 1);
               }
             }
        }
      }
    }

    // token shelf rails
    if (tokenShelf) cardShelf();

    // top rails
    difference() {
        union() {
            translate([0,-TotalY/2+RailWidth/2,AdjBoxHeight+LidH/2]) cube([TotalX,RailWidth,LidH],center = true);
            translate([0,TotalY/2-RailWidth/2,AdjBoxHeight+LidH/2]) cube([TotalX,RailWidth,LidH],center = true);
             }
        translate([0,-TotalY/2,AdjBoxHeight+RailWidth]) rotate([45,0,0]) cube([TotalX,RailWidth+0.7,RailWidth+0.7], center=true);
        translate([0,TotalY/2,AdjBoxHeight+RailWidth])  rotate([45,0,0]) cube([TotalX,RailWidth+0.7,RailWidth+0.7], center=true);
        translate([0,0,AdjBoxHeight]) lid(ipPattern = "Solid",ipTol =0);
    }

     // backstop
     translate([TotalX/2-1/2,0,TotalZ-LidH/2])cube([1,TotalY-RailWidth,LidH],center=true);

    // latches
      translate([TotalX/2-7,TotalY/2-0.1-RailWidth/2,TotalZ-LidH/2]) scale([1.5,1,1]) difference(){
        rotate([0,0,45]) cube ([2,2,LidH+1],center=true);
        translate([0,2,0]) cube ([4,4,LidH+2],center=true);
        translate([0,-2,0])cube([2,2,LidH+2], center=true);
        }
      translate([TotalX/2-7,-TotalY/2+0.1+RailWidth/2,TotalZ-LidH/2]) scale([1.5,1,1]) difference(){
        rotate([0,0,45]) cube ([2,2,LidH+1],center=true);
        translate([0,-2,0]) cube ([4,4,LidH+2],center=true);
        translate([0,2,0])cube([2,2,LidH+2], center=true);
        }
  }

  // card-pull scoops: cut LAST, through the assembled box (incl. backstop/top rim)
  // so there is finger clearance when lifting the cards out.
  if (cardScoop && (scoopEnds=="Both" || scoopEnds=="FingerEnd"))   endScoopCut(-1);
  if (cardScoop && (scoopEnds=="Both" || scoopEnds=="BackstopEnd")) endScoopCut(+1);
 }
}

// Production Box
if ((Objects == "Both") || (Objects == "Box")){
    for(nX=[0:copies-1]) {
        translate([0, (TotalY - LidH * 0.8) * nX, 0])
        intersection() {
            box();
            RCube(TotalX,TotalY,TotalZ,externalDiameter);
        }
    }
}

// Production Lid
if ((Objects == "Both")  || (Objects == "Lid")){
    for(nX=[0:copies-1]) {
        translate([-TotalX - 10, (TotalY - LidH * 0.8) * nX ,0])
        lid(ipPattern = gPattern, ipTol = gTol);
    }
}
