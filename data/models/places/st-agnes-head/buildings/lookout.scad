use <openheritage-1.scad>

// The survey gives a roof 5.16 m across by 5.58 m long, close to
// 3 m above ground. Allow about 14 cm for the overhang on either
// side. Use the horizontal boards in both photos to space the lights.
// The long axis points towards the sea. The two photographs are ten
// years apart. The aerials and small turbine follow the newer view.
$fn = 14;
board = "white-paint";
trim = "fresh-white-paint";
metal = "polished-metal";
edge = "grey-paint";
navy = "dark-blue-paint";
module box(p, s, finish=board) {
    material(finish) translate(p) cube(s);
}
module strut(p,q,r,finish=metal) {
    v = q-p;
    material(finish) translate(p)
        rotate([0,atan2(norm([v.x,v.y]),v.z),atan2(v.y,v.x)])
        cylinder(r=r,h=norm(v));
}
module elevation(w, window=0, start=0, panes=0, lights=false, rear=false) {
    // All four walls are drawn looking in from negative y.
    box([-w/2,-.015,.19],[w,.08,2.61],"concrete");
    pitch = .162;
    for(i=[0:15]) {
        z = .19+i*pitch;
        if(window>0 && z>.9 && z<2.6) {
            box([-w/2,-.036,z],[start+w/2,.055,pitch-.008]);
            box([start+window,-.036,z],[w/2-start-window,.055,pitch-.008]);
        } else box([-w/2,-.036,z],[w,.055,pitch-.008]);
    }
    for(x=[-w/2,w/2-.078]) box([x,-.06,.165],[.078,.082,2.64],trim);
    if(window>0) translate([start,0,0]) {
        box([-.03,-.05,.94],[window+.06,.05,1.66],edge);
        step = (window-.07)/panes;
        for(i=[0:panes-1]) {
            x = i*step;
            box([x+.068,-.063,1.025],[step-.068,.035,lights ? 1.102 : 1.478],
                i%3==0 ? "blue-glass" : "glass-wall");
            if(lights) box([x+.068,-.063,2.205],[step-.068,.035,.298],"blue-glass");
        }
        for(i=[0:panes]) box([i*step,-.096,.956],[.068,.064,1.641],trim);
        for(z=[.957,2.505]) box([0,-.099,z],[window,.075,.09],trim);
        if(lights) box([0,-.1,2.128],[window,.08,.077],trim);
        box([-.072,-.146,.903],[window+.144,.138,.059],trim);
    }
    if(rear) {
        box([1.13,-.055,.16],[1.095,.076,2.24],edge);
        box([1.193,-.065,.199],[.963,.06,2.135],"white-door");
        box([1.28,-.078,1.105],[.785,.03,1.077],"window-glass");
        box([1.225,-.131,1.055],[.13,.061,.027],metal);
        // Two recessed air bricks and the notice board.
        for(x=[-2.09,.22]){
            box([x,-.06,2.09],[.221,.05,.14],trim);
            for(z=[2.113:.033:2.205]) box([x+.032,-.066,z],[.155,.025,.014],edge);
        }
        box([-1.52,-.077,1.196],[.963,.053,.822],navy);
        box([-1.48,-.081,1.274],[.88,.018,.024],"gold-paint");
        box([-1.48,-.081,1.92],[.88,.018,.024],"gold-paint");
        // Entrance screen on the landward face.
        box([.68,-1.052,.14],[.122,1.072,2.15],"weathered-concrete");
        box([.68,-1.059,2.29],[.145,1.091,.046],"concrete");
        translate([2.17,-.068,.197]) rotate([0,0,103])
            box([-.953,-.047,0],[.953,.075,2.121],board);
    }
}
module cabin() {
    box([-2.63,-3.93,-.62],[5.3,6.8,.73],"weathered-concrete");
    box([-2.39,-2.61,.11],[4.78,5.22,.19],edge);
    box([-2.42,-2.66,.25],[4.84,5.32,2.55],"white-render");
    translate([0,-2.67,0]) elevation(4.88,rear=true);
    translate([0,2.67,0]) rotate([0,0,180]) {
        elevation(4.88,4.35,-2.175,4,true);
        box([-2.06,-.071,.273],[4.12,.052,.579],navy);
    }
    for(d=[-1,1]) translate([d*2.44,0,0]) rotate([0,0,90*d])
        elevation(5.34,2.15,d==1 ? .25 : -2.4,3);
    box([2.479,-1.36,1.119],[.051,.895,.786],navy);
    box([2.514,-1.3,1.232],[.018,.774,.025],"gold-paint");
    box([2.492,-2.19,.942],[.264,.516,.62],"gold-paint");
}
module cap() {
    box([-2.53,-2.77,2.779],[5.06,5.54,.092],edge);
    box([-2.58,-2.79,2.853],[5.16,5.58,.152],"weathered-lead");
    box([-2.45,-2.66,2.996],[4.9,5.32,.02],"worn-grey-stone");
    for(i=[-1,1]) {
        box([i*2.55-.027,-2.79,2.972],[.054,5.58,.061],metal);
        box([-2.58,i*2.762-.027,2.972],[5.16,.054,.061],metal);
    }
    for(x=[-1.29,0,1.29]) {
        box([x,-2.795,2.856],[.019,5.59,.182],"lead");
        box([x-.056,2.778,2.823],[.11,.061,.126],"grey-paint");
    }
    for(x=[-1.94,.37]) {
        box([x,-2.354,3.012],[.52,.58,.133],"concrete");
        box([x-.052,-2.403,3.144],[.624,.68,.054],metal);
    }
}
module fittings() {
    strut([-2.5,-2.62,1.2],[-2.5,-2.62,5.43],.027);
    for(z=[1.49,2.68]) box([-2.545,-2.68,z],[.197,.12,.079],edge);
    // Folded blue pennant, with the point below the top of the hoist.
    translate([-2.49,-2.62,5.27]) rotate([90,0,7]) material(navy)
        linear_extrude(height=.02) polygon([[0,0],[.28,-.255],[.45,-.328],[.79,-.528],[.39,-.485],[0,-.477]]);
    strut([2.556,-.274,.18],[2.556,-.274,5.10],.034,edge);
    strut([2.556,-.274,5.10],[2.556,-.274,5.86],.014);
    for(z=[.67,1.58,2.41,3.61,4.24]) box([2.435,-.334,z],[.183,.115,.068],edge);
    for(y=[-2.48,2.48]) strut([2.556,-.274,4.127],[2.466,y,3.046],.009,edge);
    strut([2.1,-2.348,3.01],[2.1,-2.348,4.702],.045);
    strut([2.1,-2.586,4.702],[2.1,-2.185,4.702],.089);
    for(i=[0:2]) translate([2.1,-2.594,4.702]) rotate([0,17+120*i,0])
        linear_extrude_blade();
}
module linear_extrude_blade() {
    material(trim) rotate([90,0,0]) linear_extrude(height=.035)
        polygon([[-.028,0],[-.086,.425],[.004,.641],[.038,.637],[.028,.018]]);
}
cabin();
cap();
fittings();

// The enclosing wires can be seen in both photographs. The run of
// the far fence, the pitch of the posts and the gate width are estimates.
module post(x,y,thickness=.092,height=1.09) {
    box([x-thickness/2,y-thickness/2,-.63],[thickness,thickness,height+.63],"silvered-timber");
    for(z=[.47,.85]) box([x-.018,y-thickness/2-.012,z],[.036,.022,.032],"iron");
}
module fence() {
    a = 3.64;
    b = 4.12;
    for(d=[-1,1]) {
        for(y=[-b,0,b]) post(d*a,y,y==0 ? .102 : .159,1.095+.062*d);
        for(z=[.45,.84]) strut([d*a,-b,z],[d*a,b,z],.009,edge);
        strut([d*a,b,.842],[d*(a-.858),b,-.08],.072,"silvered-timber");
        strut([d*a,b,.842],[d*a,b-.858,-.08],.071,"silvered-timber");
    }
    for(x=[-1.78,.11,1.88]) post(x,b);
    for(x=[-1.64,.52,2.07]) post(x,-b,x<0 ? .113 : .162,1.16);
    for(z=[.45,.84]) {
        strut([-a,b,z],[a,b,z],.009,edge);
        strut([-a,-b,z],[.52,-b,z],.009,edge);
        strut([2.07,-b,z],[a,-b,z],.009,edge);
    }
    // Five galvanised rails between two uprights, with the latch on the left.
    for(i=[0:4]) {
        z = .185 + i*.233;
        strut([.67,-b-.025,z],[1.927,-b-.025,z],i==0||i==4 ? .034 : .026,"fresh-white-paint");
        strut([.67,-b-.025,z-.024],[1.927,-b-.025,z-.024],.014,"grey-paint");
    }
    box([.524,-b-.121,.84],[.223,.075,.054],"iron");
    box([.6,-b-.098,.803],[.046,.044,.18],"grey-paint");

    for(x=[.67,1.927]) {
        strut([x,-b-.025,.176],[x,-b-.025,1.154],.035,"fresh-white-paint");
        for(z=[.296,.972]) strut([x,-b-.025,z-.04],[x,-b-.025,z+.04],.042,"iron");
        for(z=[.28,.97]) strut([x,-b,z],[x+(x<1 ? -.141 : .142),-b,z],.022,"iron");
    }
    strut([.52,-b,.817],[-.32,-b,.022],.067,"silvered-timber");
    box([2.928,-b-.025,.39],[.487,.05,.444],navy);
    box([2.96,-b-.053,.484],[.419,.024,.027],"gold-paint");
    // Landing and the narrow hard surface at the gate.
    box([.57,-4.58,-.34],[1.47,1.77,.483],"weathered-concrete");
}
fence();
