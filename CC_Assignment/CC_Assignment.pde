// --- DATA + VARIABLES ---

Table moonData; // CSV 
Moon[] moons;   // holds all 100 elements 

float centreX, centreY;
float clockRadius = 260;
float outerRadius = 330;
float rightColumnX = 1145; // left edge of texton rightside

PFont headingFont; 
PFont bodyFont;    

// Animation settings
float rotationDuration = 48000; // time for 1 rotation in ms
float innerPulse = 5.5;          // inner moon expansion
float outerPulse = 5;           // outer moon expansion
float pulseRange = 0.15;        // how wide pulse spreads

// Pause/play state
boolean animationPaused = false;
boolean spaceHeld = false; // spacebar not held by default 
int pauseStarted = 0;       // records pause
int totalPausedTime = 0;    // tracks paused time to prevent animation jumping forward

// Bg particle settings 
int particleCount = 70;
float particleSpeed = 0.18;      // max.movement per frame
float connectionDistance = 95;  // max.dist for a connecting line
Particle[] particles;

// --- SETUP ---

void setup() {
size(1360, 800); // canvas
smooth();

// fonts
headingFont = createFont("Arial Bold", 16, true);
bodyFont = createFont("Arial", 14, true);
textFont(bodyFont);

// Import MoonLog dataset
moonData = loadTable("Moon Logs CSV.csv", "header");
println(moonData.getRowCount());

// centre clock
centreX = width / 2.0;
centreY = height / 2.0;

// one moon object for each row
moons = new Moon[moonData.getRowCount()];

for (int i = 0; i < moons.length; i++) {
  moons[i] = new Moon(moonData.getRow(i));
}

// calculate where each Moon should appear
positionMoons();
setupParticles(); // for bg
}

// --- MAIN DRAW LOOP ---

void draw() {
background(10, 12, 25);
drawParticles(); // draw bg behind everythign
textFont(bodyFont); 

// calculate angle needed to position the moving clock hand
float handAngle = getClockAngle();

drawClock();
drawOuterOrbit();
drawClockHand(handAngle);

Moon hoveredMoon = null;

// detect which Moon being hovered
for (int i = 0; i < moons.length; i++) {

  if (dist(mouseX, mouseY, moons[i].x, moons[i].y)
      < moons[i].moonSize / 2) {

    hoveredMoon = moons[i];
    break;
  }
}

// Update the animation and display every Moon
for (int i = 0; i < moons.length; i++) {

  moons[i].updateAnimation(
    moons[i] == hoveredMoon, handAngle
  );

  // Draw non-hovered moons first
  if (moons[i] != hoveredMoon) {
    moons[i].display();
  }
}

// Draw the hovered Moon above the others
if (hoveredMoon != null) {
  hoveredMoon.display();
  hoveredMoon.showDetails();
}

drawInterface();         // display title + visual keys
drawPlaybackIndicator(); // pause/resume control
}

// --- BACKGROUND PARTICLES ---

// Particle background adapted from thelumiereguy's "Particles" file on GitHub
// Copyright 2022 Piyush Pradeepkumar (thelumiereguy)
// Source: https://github.com/thelumiereguy/CreativeCodingExamples/tree/master/compose_common/src/commonMain/kotlin/dev/thelumiereguy/creative_coding_compose/examples/particles
// Licence: Apache License 2.0 (see LICENSE - Particles.txt)
// Adapted to Processing Java with changes to particle size, speed, opacity, movement + connection distance


// Create the particles once
void setupParticles() {
  particles = new Particle[particleCount]; // array to hold particles

  for (int i = 0; i < particles.length; i++) { // loop through array positions
    particles[i] = new Particle();
  }
}

void drawParticles() {
  pushStyle(); // saves existing design settings 

  // keep particles moving independent from clock
  for (Particle p : particles) {
    p.update();
  }

  // connect nearby particles
  strokeWeight(0.6);

  for (int i = 0; i < particles.length; i++) {
    for (int j = i + 1; j < particles.length; j++) {

      Particle a = particles[i];
      Particle b = particles[j];

      // calculate distance between particles
      float distance = dist(a.x, a.y, b.x, b.y);

      if (distance < connectionDistance) {

        // fade lines as particles move further apart
        float opacity = map(distance, 0, connectionDistance, 75, 0);

        stroke(115, 135, 185, opacity);
        line(a.x, a.y, b.x, b.y);
      }
    }
  }

  // draw particles above the connecting lines
  for (Particle p : particles) {
    p.display();
  }

  popStyle(); // restores saved settings to keep non bg unaffected
}

// --- PARTICLE CLASS ---

class Particle {

  float x, y;
  float vx, vy;
  float diameter;
  float opacity;

  Particle() {

    // Random starting position
    x = random(width);
    y = random(height);

    // Random direction and speed
    float angle = random(TWO_PI);
    float speed = random(particleSpeed * 0.4, particleSpeed);

    vx = cos(angle) * speed;
    vy = sin(angle) * speed;

    // random particle size and opacity
    diameter = random(1.5, 3.0);
    opacity = random(180, 210);
  }

  void update() {

    // move particles
    x += vx;
    y += vy;

    // bounce off horizontal edges
    if (x < 0 || x > width) {
      vx = -vx;
      x = constrain(x, 0, width);
    }

    // bounce off vertical edges
    if (y < 0 || y > height) {
      vy = -vy;
      y = constrain(y, 0, height);
    }
  }

  void display() {
    noStroke();
    fill(145, 165, 205, opacity);
    circle(x, y, diameter);
  }
}

// --- 24-HOUR CLOCK ---

void drawClock() {

// draw clock outline
noFill();
stroke(100, 110, 140);
strokeWeight(1);
circle(centreX, centreY, clockRadius * 2);

// Create 24 hour markings
for (int i = 0; i < 24; i++) {

  // calculate angle of each hour
  float angle = TWO_PI * i / 24 - HALF_PI;

  // calculate circular coordinates
  float x = centreX + cos(angle) * clockRadius;
  float y = centreY + sin(angle) * clockRadius;

  // Draw hour markers
  fill(180, 185, 200);
  noStroke();
  circle(x, y, 4);

  // position the hour no.s
  float labelX = centreX + cos(angle) * (clockRadius + 22);
  float labelY = centreY + sin(angle) * (clockRadius + 22);

  textAlign(CENTER, CENTER);
  textSize(12);
  text(nf(i, 2), labelX, labelY);
}
}

// --- OUTER ORBIT ---

void drawOuterOrbit() {

// separate orbit for moons without sighting times 
noFill();
stroke(65, 72, 96);
strokeWeight(1);

circle(centreX, centreY, outerRadius * 2);
}

// --- CLOCK ANIMATION ---

float getClockAngle() {

// freeze the animation time while paused
int now = animationPaused ? pauseStarted : millis();
int elapsed = now - totalPausedTime;

// calculate progress through one full rotation
float progress = (elapsed % rotationDuration)
  / rotationDuration; // progress as a value from 0 - 1

// return current angle of the clockhand - starts at 12
return progress * TWO_PI - HALF_PI;
}

void drawClockHand(float angle) {

float handLength = clockRadius - 5;

// calculate moving position of clockhand's tip  
float handX = centreX + cos(angle) * handLength;
float handY = centreY + sin(angle) * handLength;

// draw clockhand behind moons
stroke(180, 195, 220, 170);
strokeWeight(1.5);

line(centreX, centreY, handX, handY);

// draw clokc central point 
noStroke();
fill(190, 205, 230);
circle(centreX, centreY, 6);

// draw point on hand
fill(210, 220, 240);
circle(handX, handY, 4);
}

// --- PAUSE AND RESUME ---

void togglePlayback() {
if (animationPaused) {
  // exclude time spent paused so hand resumes in place
  totalPausedTime += millis() - pauseStarted;
  animationPaused = false;
} else {
  pauseStarted = millis();
  animationPaused = true;
}
}

void keyPressed() {
// press space once to pause or resume
if (key == ' ' && !spaceHeld) {
  spaceHeld = true;
  togglePlayback();
}
}

void keyReleased() {
if (key == ' ') {
  spaceHeld = false;
}
}

void drawPlaybackIndicator() {
pushStyle(); // keep control's drawing settings separate

// control centred beneath clock
float buttonX = centreX - 65;
float buttonY = height - 44;
stroke(65, 72, 96);
strokeWeight(1);
fill(23, 29, 48);
rect(buttonX, buttonY, 130, 23, 5);

noStroke();
fill(190, 205, 230);

// centre the icon + label together udner clock
textFont(bodyFont);
textSize(12);
String label = animationPaused ? "Play" : "Pause";
float iconWidth = 9;
float gap = 8;
float groupWidth = iconWidth + gap + textWidth(label);
float iconX = centreX - groupWidth / 2;

// play = triangle , pause = 2 bars
if (animationPaused) {
  triangle(iconX, buttonY + 6,
    iconX, buttonY + 17,
    iconX + iconWidth, buttonY + 11.5);
} else {
  rect(iconX, buttonY + 6, 3, 11);
  rect(iconX + 6, buttonY + 6, 3, 11);
}

textAlign(LEFT, CENTER);
text(label, iconX + iconWidth + gap, buttonY + 11.5);
textAlign(CENTER, CENTER);

fill(150, 160, 185);
textSize(10);
text("SPACEBAR / CLICK", centreX, height - 10);
popStyle();
}

void mousePressed() {
// control clickable too
if (mouseX >= centreX - 65 && mouseX <= centreX + 65 &&
    mouseY >= height - 44 && mouseY <= height - 21) {
  togglePlayback();
}
}

// --- MOON POSITIONING ---

void positionMoons() {

int outerCount = 0;

// count unseen + future moons
for (int i = 0; i < moons.length; i++) {

  if (!moons[i].status.equals("Seen")) {
    outerCount++;
  }
}

int outerIndex = 0;

for (int i = 0; i < moons.length; i++) {

  Moon m = moons[i];

  float angle;
  float radius;

  if (m.status.equals("Seen")) {

    // separate sighting time into hours/minutes
    String[] parts = split(m.time, ':');

    int hour = int(parts[0]);
    int minute = int(parts[1]);

    // convert sighttime into decimal value
    float decimalTime = hour + minute / 60.0;

    // convert sighttime into clock angle
    angle = TWO_PI * decimalTime / 24 - HALF_PI;

    // collision avoidance: find position without overlap
   for (radius = clockRadius - 22; radius >= 20; radius--) {

      float testX = centreX + cos(angle) * radius;
      float testY = centreY + sin(angle) * radius;

      boolean overlapping = false;

      // checks previously positioned seen moons
      for (int j = 0; j < i; j++) {

        Moon other = moons[j];

        if (other.status.equals("Seen")) {

          // calculate dist between 2 moons
          float distance = dist(
            testX, testY, other.x, other.y
          );

          // min.distance 6px gap between moon edges
          float minDistance =
            (m.moonSize + other.moonSize) / 2 + 6;

          if (distance < minDistance) {
            overlapping = true;
            break;
          }
        }
      }

      // stop moving inwards when position is found
      if (!overlapping) {
        break;
      }
    }

    if (radius < 20) {
      println("More space needed for day " + m.day);
    }

  } else {

    // arrange unseen and future moons in date order
    // these positions do not represent sighting times
    angle = TWO_PI * outerIndex / outerCount - HALF_PI;
    radius = outerRadius;

    outerIndex++;
  }

  // store the angle for pulsing anim.
  m.moonAngle = angle;

  // store calculated position inside each Moon object
  m.x = centreX + cos(angle) * radius;
  m.y = centreY + sin(angle) * radius;
}
}

// --- TITLE AND KEY VISUALS ---

void drawInterface() {
pushStyle(); // keep text + colour settings separate from clock
textFont(bodyFont);
textAlign(LEFT, TOP);

// project title + subtitle
fill(230, 225, 210);
textSize(32);
text("MOON LOG", 32, 32);
fill(150, 160, 185);
textSize(13);
text("100 DAYS OF LUNAR OBSERVATION", 34, 79);

// observation status key on left
fill(230, 225, 210);
textFont(headingFont); 
textSize(14);
text("OBSERVATIONS", 34, 140);
textFont(bodyFont); 

// moon keys smaller  
drawStatusKey(195, "Seen", "Personally observed", true, 255, 30);
drawStatusKey(255, "Not Seen", "No personal sighting", false, 255, 24);
drawStatusKey(315, "Future", "Not yet observed", false, 95, 24);

// each orbit represents
fill(230, 225, 210);
textFont(headingFont); 
textSize(12);
text("INNER CLOCK", 34, 385);
textFont(bodyFont); 
fill(150, 160, 185);
textSize(11);
text("Position = sighting time", 34, 406);

fill(230, 225, 210);
textFont(headingFont); 
textSize(13);
text("OUTER ORBIT", 34, 445);
textFont(bodyFont); 
fill(150, 160, 185);
textSize(11);
text("Position = date order", 34, 466);
text("No sighting time recorded", 34, 483);

// hover instruction
textSize(12);
text("Hover to see specific data", 20, height - 42);

// personal moon shape guide on right
fill(230, 225, 210);
textFont(headingFont); 
textSize(15);
text("MOON SHAPES", rightColumnX, 42);
textFont(bodyFont); 
fill(150, 160, 185);
textSize(12);
text("My illumination categories", rightColumnX, 65);

// my ranges for shape %
String[] names = {"New Moon", "Crescent", "Half", "Three-quarters", "Full"};
String[] ranges = {"0%", "1–39%", "40–62%", "63–89%", "90–100%"};
float[] examples = {0, 0.20, 0.50, 0.75, 1.0};

for (int i = 0; i < names.length; i++) {
  float y = 104 + i * 48;

 
  drawMoonSymbol(rightColumnX + 18, y, 30, examples[i], true, 255);
  fill(230, 225, 210);
  textSize(13);
  text(names[i], rightColumnX + 45, y - 15);
  fill(150, 160, 185);
  textSize(12);
  text(ranges[i], rightColumnX + 45, y + 2);
}

fill(150, 160, 185);
textSize(11);
text("Seen: recorded illumination", rightColumnX, 326);
text("Other moons: representative shapes", rightColumnX, 343);
popStyle();
}

// draw each moon key's opacity/size
void drawStatusKey(float y, String name, String description,
boolean seen, float opacity, float diameter) {

drawMoonSymbol(52, y, diameter, 0.75, seen, opacity);
fill(230, 225, 210);
textSize(14);
text(name, 82, y - 14);
fill(150, 160, 185);
textSize(12);
text(description, 82, y + 4);
}


// --- REUSABLE MOON SHAPE ---

// draw a moon at any position, using a given diameter and illumination
// used by both the moon objects and the visual keys
void drawMoonSymbol(float x, float y, float diameter, float phase,
boolean seen, float opacity) {

pushStyle();
pushMatrix(); // save  current coordinate syst.
translate(x, y);
float r = diameter / 2;

// dark, unlit moon part
fill(30, 36, 55, opacity);
stroke(100, 110, 145, opacity);
strokeWeight(0.7);
circle(0, 0, diameter);
noStroke();

// illuminated colour according to observation status
if (seen) {
  fill(230, 225, 210, opacity);
} else {
  fill(130, 140, 195, opacity);
}

if (phase > 0) {
  beginShape();

  // curved outer edge
  for (float a = -HALF_PI; a < HALF_PI; a += 0.05) {
    vertex(cos(a) * r, sin(a) * r);
  }
  vertex(0, r);

  // inner curve changes according to illumination % value
  for (float a = HALF_PI; a > -HALF_PI; a -= 0.05) {
    vertex(cos(a) * r * (1 - 2 * phase), sin(a) * r);
  }
  vertex(0, -r);
  endShape(CLOSE);
}

popMatrix();
popStyle();
}


// --- MOON CLASS ---

class Moon {

// individ. observation data
int day;
String date;
String status;
String time;
String shape;
float illumination;

float x, y;        // canvas position
float moonAngle;   
float moonSize;    // og diameter
float currentSize; // animated Moon diameter

// constructor - reads CSV data/sets moon size
Moon(TableRow row) {

  day = row.getInt("day");
  date = row.getString("date");
  status = row.getString("status");
  time = row.getString("time");
  shape = row.getString("shape");
  illumination = row.getFloat("illumination");

  // Make personally observed moons larger
  if (status.equals("Seen")) {
    moonSize = 36;
  } else {
    moonSize = 24;
  }

  currentSize = moonSize;
}

// --- ILLUMINATION ---

float getIllumination() {

  // use recorded % 
  if (!Float.isNaN(illumination) && status.equals("Seen")) {
    return constrain(illumination / 100.0, 0, 1);
  }

  // otherwise use personal shape range%
  String category = shape.toLowerCase().trim();

  if (category.equals("new moon")) {
    return 0;
  } else if (category.equals("crescent")) {
    return 0.20;
  } else if (category.equals("half")) {
    return 0.50;
  } else if (category.startsWith("three")) {
    return 0.75;
  } else if (category.equals("full")) {
    return 1.0;
  }

  return 0.5;
}

// --- PULSING AND HOVER ANIMATION ---

void updateAnimation(boolean hovering, float handAngle) {

  float targetSize = moonSize;

  // calculate the shortest angular distance between
  // the Moon and the moving clock hand
  float difference = abs(atan2(
    sin(handAngle - moonAngle),
    cos(handAngle - moonAngle)
  ));

  // give outer moons wider pulse range
  float range = pulseRange;
  if (!status.equals("Seen")) {
    range = 0.32;
  }

  // only pulse while playing; paused moons normal
  if (!animationPaused && difference < range) {

    // convert angular distance into value from 0 - 1
    float proximity = 1 - difference / range;

    // cosine use for smoother pulse (max. multiplier = 1.4)
    float pulse = 0.7 - 0.7 * cos(proximity * PI);

    // control expansion of innermoon pulse 
    if (status.equals("Seen")) {
      targetSize = moonSize + pulse * innerPulse;

    // expansion of outermoon pulse
    } else {
      targetSize = moonSize + pulse * outerPulse;
    }
  }

  // hover prioritised over pulsing
  if (hovering) {
    targetSize = moonSize + 18;
  }

  // outermoons change size more slowly than inner - unless hovered
  if (status.equals("Seen") || hovering) {
    currentSize = lerp(currentSize, targetSize, 0.15);  // lerp funct. smooths transition of size change
  } else {
    currentSize = lerp(currentSize, targetSize, 0.06);
  }
}

// --- DISPLAY ---

void display() {

  // future moons -reduced opacity
  float opacity = 255;
  if (status.equals("Future")) {
    opacity = 95;
  }

  // draws each moon using own data
  drawMoonSymbol(x, y, currentSize, getIllumination(),
    status.equals("Seen"), opacity);
}


// --- OBSERV. DETAILS ---

void showDetails() {

  pushStyle();
  // hover panel placement under
  float panelX = rightColumnX;
  float panelY = 398;

  stroke(65, 72, 96);
  strokeWeight(1);
  fill(23, 29, 48);
  rect(panelX, panelY, 225, 230, 8);

  // display observation number/date
  fill(230, 225, 210);
  textAlign(LEFT, TOP);
  textFont(headingFont);
  textSize(16);
  text("DAY " + nf(day, 3), panelX + 15, panelY + 15);
  textFont(bodyFont);
  textSize(13);
  text(date, panelX + 15, panelY + 45);
  text("Status: " + status, panelX + 15, panelY + 72);
  text("Shape: " + shape, panelX + 15, panelY + 99);

  // show recorded seensighting info 
  if (status.equals("Seen")) {
    text("Time: " + time, panelX + 15, panelY + 126);
    if (!Float.isNaN(illumination)) {
      text("Illumination: " + illumination + "%",
        panelX + 15, panelY + 153);
    }
  } else {
    fill(150, 160, 185);
    text("No personal sighting time", panelX + 15, panelY + 126);
  }
  popStyle();
}
}
