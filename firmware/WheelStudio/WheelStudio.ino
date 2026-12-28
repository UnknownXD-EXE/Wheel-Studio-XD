// Uno / classic Nano, ATmega328P. D13 is the only safe LED output.
#include <Arduino.h>
#include <util/atomic.h>

volatile uint16_t ticks;
volatile uint16_t missed;
const int8_t transitions[] = {0,-1,1,0, 1,0,0,-1, -1,0,0,1, 0,1,-1,0};
uint8_t stableAB, candidateAB, repeats;

ISR(TIMER1_COMPA_vect) {
  uint8_t s = (PIND >> 2) & 3;
  if (candidateAB != s) {
    candidateAB = s;
    repeats = 1;
  } else if (repeats < 3 && ++repeats == 3 && stableAB != s) {
    if ((stableAB ^ s) == 3) ++missed;
    ticks += transitions[4 * stableAB + s];
    stableAB = s;
  }
}

bool hello = true, forcePos = true, knobPending = false;
uint16_t buttons;
uint8_t sample[9], accepted[9];
uint32_t changed[9], lastButtons, lastPosition, lastAnalog[4], lastStats;
int lastRaw[4] = {-100,-100,-100,-100};
char line[32];
uint8_t used;
void command(char *s) {
  if (!strcmp(s, "PING")) hello = true;
  if (!strcmp(s, "R")) {
    ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { ticks = 0; }
    forcePos = true;
  }
  if (!strcmp(s, "LED 13 1")) digitalWrite(13, HIGH);
  if (!strcmp(s, "LED 13 0")) digitalWrite(13, LOW);
}

void setup() {
  Serial.begin(115200);
  for (byte pin=2; pin<=12; ++pin) pinMode(pin, INPUT_PULLUP);
  pinMode(13, OUTPUT);
  for (byte i=0; i<9; ++i) {
    accepted[i] = sample[i] = !digitalRead(4+i);
    if (i && accepted[i]) buttons |= 1U << (i-1);
  }
  stableAB = candidateAB = (PIND >> 2) & 3;
  noInterrupts();
  TCCR1A = TCCR1B = 0;
  TCNT1 = 0;
  OCR1A = F_CPU/8/2000 - 1;
  TCCR1B = _BV(WGM12) | _BV(CS11);
  TIMSK1 = _BV(OCIE1A);
  interrupts();
}

void loop() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (used && used < sizeof(line)) { line[used] = 0; command(line); }
      used = 0;
    } else if (used < sizeof(line)) line[used++] = c;
  }
  uint32_t now = millis();
  static bool dirty = true;
  for (byte i=0; i<9; ++i) {
    byte v = !digitalRead(4+i);
    if (sample[i] != v) { sample[i] = v; changed[i] = now; }
    if (accepted[i] != v && now - changed[i] >= 15) {
      accepted[i] = v;
      if (!i) { if (v) knobPending = true; }
      else { bitWrite(buttons,i-1,v); dirty = true; }
    }
  }
  if (Serial.availableForWrite() < 32) return;
  if (hello) {
    Serial.println(F("HELLO wheelstudio 1.1"));
    hello = false; dirty = forcePos = true;
    for (byte i=0;i<4;++i) lastRaw[i] = -100;
    return;
  }
  if (knobPending) { Serial.println(F("Press")); knobPending = false; return; }
  if (dirty || now-lastButtons >= 250) {
    Serial.print(F("Btn: ")); Serial.println(buttons);
    lastButtons = now; dirty = false; return;
  }
  uint16_t p, m;
  ATOMIC_BLOCK(ATOMIC_RESTORESTATE) { p = ticks; m = missed; }
  static uint16_t prev;
  if (forcePos || now-lastPosition >= 250 || (prev != p && now-lastPosition >= 2)) {
    Serial.print(F("Position: ")); Serial.println((int16_t)p);
    prev = p; lastPosition = now; forcePos = false; return;
  }
  if (now-lastStats >= 1000) {
    Serial.print(F("Lost: ")); Serial.println(m); lastStats = now; return;
  }
  static uint32_t nextADC;
  static byte ch;
  if ((int32_t)(now-nextADC) < 0) return;
  nextADC = now + 3;
  ch = (ch+1)%4;
  analogRead(A0+ch);
  int v = analogRead(A0+ch);
  if (abs(v-lastRaw[ch]) < 3 && now-lastAnalog[ch] < 250) return;
  Serial.print(F("Analog: ")); Serial.print(ch); Serial.print(' '); Serial.println(v);
  if (!ch) { Serial.print(F("Hand: ")); Serial.println(v); }
  lastRaw[ch] = v; lastAnalog[ch] = now;
}
