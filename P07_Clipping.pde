// Konstanta 4-bit outcode dengan urutan bit [Top, Bottom, Right, Left]
final int INSIDE = 0; // 0000 (di dalam jendela)
final int LEFT   = 1; // 0001 (x < xmin)
final int RIGHT  = 2; // 0010 (x > xmax)
final int BOTTOM = 4; // 0100 (y > ymax, karena sumbu Y layar mengarah ke bawah)
final int TOP    = 8; // 1000 (y < ymin)

// Batas jendela clipping (Window)
float xmin = 200, ymin = 150, xmax = 500, ymax = 400;

// Batas area pemetaan tujuan (Viewport) di pojok kanan-atas
float vx0 = 560, vy0 = 20, vx1 = 780, vy1 = 190;

// Koordinat awal kedua ujung garis (bisa diseret dengan mouse)
float[] A = {60, 80};
float[] B = {650, 480};

// Penanda titik yang sedang diseret: -1 (tidak ada), 0 (titik A), 1 (titik B)
int drag = -1;
final float RADIUS_DRAG = 15;

void setup() {
  size(800, 600);
}

void draw() {
  background(250);

  // 1. Visualisasi garis perpanjangan 9 region dan label outcode-nya
  gambarGridRegion();

  // 2. Visualisasi jendela clipping (Window)
  noFill();
  stroke(0);
  strokeWeight(2);
  rect(xmin, ymin, xmax - xmin, ymax - ymin);

  fill(0);
  noStroke();
  textSize(11);
  text("WINDOW CLIPPING (" + int(xmax - xmin) + "x" + int(ymax - ymin) + ")", xmin, ymin - 6);

  // 3. Garis asli sebelum clipping (abu-abu putus-putus)
  stroke(160);
  strokeWeight(1.5);
  gambarGarisPutus(A[0], A[1], B[0], B[1], 6, 4);

  // Hitung outcode awal kedua ujung secara real-time
  int cA = outcode(A[0], A[1]);
  int cB = outcode(B[0], B[1]);

  // 4. Jalankan algoritma Cohen-Sutherland
  float[] hasil = cohenSutherland(A[0], A[1], B[0], B[1]);

  // Jika garis lolos (diterima penuh atau dipotong), gambar dengan warna hijau
  if (hasil != null) {
    stroke(16, 185, 129);
    strokeWeight(4);
    line(hasil[0], hasil[1], hasil[2], hasil[3]);

    // Penanda kecil pada titik potong hasil clipping
    noStroke();
    fill(16, 185, 129);
    ellipse(hasil[0], hasil[1], 7, 7);
    ellipse(hasil[2], hasil[3], 7, 7);
  }

  // 5. Visualisasi Viewport dan pemetaan hasil clipping (windowToViewport)
  fill(255); // latar putih solid agar grid region tidak menembus area viewport
  stroke(30, 90, 200);
  strokeWeight(2);
  rect(vx0, vy0, vx1 - vx0, vy1 - vy0);

  fill(30, 90, 200);
  noStroke();
  textSize(11);
  text("VIEWPORT (" + int(vx1 - vx0) + "x" + int(vy1 - vy0) + ")", vx0, vy1 + 14);

  float[] vA = null;
  float[] vB = null;
  if (hasil != null) {
    // Petakan titik ujung hasil clipping dari koordinat Window ke Viewport
    vA = windowToViewport(hasil[0], hasil[1], xmin, ymin, xmax, ymax, vx0, vy0, vx1, vy1);
    vB = windowToViewport(hasil[2], hasil[3], xmin, ymin, xmax, ymax, vx0, vy0, vx1, vy1);
    stroke(16, 185, 129);
    strokeWeight(3);
    line(vA[0], vA[1], vB[0], vB[1]);

    noStroke();
    fill(16, 185, 129);
    ellipse(vA[0], vA[1], 6, 6);
    ellipse(vB[0], vB[1], 6, 6);
  } else {
    pushStyle();
    fill(180);
    noStroke();
    textSize(11);
    textAlign(CENTER, CENTER);
    text("Ditolak (Kosong)", (vx0 + vx1) / 2.0, (vy0 + vy1) / 2.0);
    popStyle();
  }

  // 6. Gambar titik ujung interaktif A dan B yang dapat diseret mouse
  gambarTitikUjung(A[0], A[1], "A", cA, drag == 0);
  gambarTitikUjung(B[0], B[1], "B", cB, drag == 1);

  // 7. Judul di kiri-atas dan panel informasi real-time di bagian bawah
  fill(40);
  noStroke();
  textSize(13);
  text("P07: Cohen-Sutherland & Window-to-Viewport  |  Drag A/B, Tekan 'R' Reset", 18, 22);

  gambarPanelInfo(cA, cB, hasil, vA, vB);
}

int outcode(float x, float y) {
  int code = INSIDE;

  if (x < xmin)      code |= LEFT;    // set bit 0 (0001)
  else if (x > xmax) code |= RIGHT;   // set bit 1 (0010)

  // Pada layar Processing, Y membesar ke bawah: y < ymin = atas (TOP)
  if (y < ymin)      code |= TOP;     // set bit 3 (1000)
  else if (y > ymax) code |= BOTTOM;  // set bit 2 (0100)

  return code;
}

float[] cohenSutherland(float x0, float y0, float x1, float y1) {
  int c0 = outcode(x0, y0);
  int c1 = outcode(x1, y1);

  // Batas iterasi pengaman (secara teori selesai dalam <= 4 iterasi)
  for (int iter = 0; iter < 10; iter++) {
    // 1. Trivial Accept: kedua ujung berada di dalam jendela (OR == 0000)
    if ((c0 | c1) == 0) {
      return new float[] {x0, y0, x1, y1};
    }
    // 2. Trivial Reject: kedua ujung berada di luar pada sisi yang sama (AND != 0000)
    if ((c0 & c1) != 0) {
      return null;
    }

    // 3. Clipping: pilih salah satu ujung yang masih berada di luar jendela
    int cOut = (c0 != 0) ? c0 : c1;
    float x = 0, y = 0;

    // Hitung titik potong dengan tepi jendela sesuai bit aktif pada cOut
    if ((cOut & TOP) != 0) {
      x = x0 + (x1 - x0) * (ymin - y0) / (y1 - y0);
      y = ymin;
    } else if ((cOut & BOTTOM) != 0) {
      x = x0 + (x1 - x0) * (ymax - y0) / (y1 - y0);
      y = ymax;
    } else if ((cOut & RIGHT) != 0) {
      y = y0 + (y1 - y0) * (xmax - x0) / (x1 - x0);
      x = xmax;
    } else { // (cOut & LEFT) != 0
      y = y0 + (y1 - y0) * (xmin - x0) / (x1 - x0);
      x = xmin;
    }

    // Ganti titik ujung yang berada di luar dengan titik potong lalu hitung ulang outcode
    if (cOut == c0) {
      x0 = x;
      y0 = y;
      c0 = outcode(x0, y0);
    } else {
      x1 = x;
      y1 = y;
      c1 = outcode(x1, y1);
    }
  }
  return null;
}

float[] windowToViewport(float xw, float yw,
                         float wxmin, float wymin, float wxmax, float wymax,
                         float vxmin, float vymin, float vxmax, float vymax) {
  float sx = (vxmax - vxmin) / (wxmax - wxmin);
  float sy = (vymax - vymin) / (wymax - wymin);
  float xv = vxmin + (xw - wxmin) * sx;
  float yv = vymin + (yw - wymin) * sy;
  return new float[] {xv, yv};
}

void gambarGridRegion() {
  stroke(215);
  strokeWeight(1);
  // Garis perpanjangan tepi window untuk memperlihatkan 9 region outcode
  gambarGarisPutus(xmin, 35, xmin, 505, 4, 4);
  gambarGarisPutus(xmax, 35, xmax, 505, 4, 4);
  gambarGarisPutus(0, ymin, width, ymin, 4, 4);
  gambarGarisPutus(0, ymax, width, ymax, 4, 4);

  pushStyle();
  fill(185);
  noStroke();
  textSize(11);
  textAlign(CENTER, CENTER);
  // Baris Atas (y < ymin)
  text("1001", 100, 95);
  text("1000", 350, 95);
  text("1010", 530, 95);
  // Baris Tengah (ymin <= y <= ymax)
  text("0001", 100, 275);
  text("0000", 350, 275);
  text("0010", 670, 285);
  // Baris Bawah (y > ymax)
  text("0101", 100, 455);
  text("0100", 350, 455);
  text("0110", 670, 455);
  popStyle();
}

void gambarGarisPutus(float x0, float y0, float x1, float y1, float panjangDash, float jeda) {
  float jarak = dist(x0, y0, x1, y1);
  if (jarak == 0) return;
  float ux = (x1 - x0) / jarak;
  float uy = (y1 - y0) / jarak;
  float langkah = panjangDash + jeda;
  for (float d = 0; d < jarak; d += langkah) {
    float dAkhir = min(d + panjangDash, jarak);
    line(x0 + ux * d, y0 + uy * d, x0 + ux * dAkhir, y0 + uy * dAkhir);
  }
}

void gambarTitikUjung(float x, float y, String nama, int code, boolean sedangDrag) {
  // Cincin penanda saat titik sedang diseret
  if (sedangDrag) {
    noFill();
    stroke(220, 60, 60, 140);
    strokeWeight(2);
    ellipse(x, y, 22, 22);
  }
  noStroke();
  fill(220, 60, 60);
  ellipse(x, y, 12, 12);

  // Label nama titik & outcode 4-bit di dekat handle
  float lx = (x > width - 85) ? x - 74 : x + 10;
  float ly = (y < 25) ? y + 18 : y - 10;
  fill(30);
  textSize(11);
  text(nama + " (" + binary(code, 4) + ")", lx, ly);
}

void gambarPanelInfo(int cA, int cB, float[] hasil, float[] vA, float[] vB) {
  fill(242);
  stroke(210);
  strokeWeight(1);
  rect(0, 505, width, 95);

  noStroke();
  textSize(12);

  // Baris 1: Outcode, koordinat asli, dan status
  fill(20);
  text("Outcode A: " + binary(cA, 4) + "  (" + nf(A[0], 0, 1) + ", " + nf(A[1], 0, 1) + ")", 18, 528);
  text("Outcode B: " + binary(cB, 4) + "  (" + nf(B[0], 0, 1) + ", " + nf(B[1], 0, 1) + ")", 260, 528);

  String status;
  if ((cA | cB) == 0) {
    status = "TRIVIAL ACCEPT";
    fill(10, 140, 95);
  } else if (hasil == null) {
    if ((cA & cB) != 0) status = "TRIVIAL REJECT";
    else                status = "DITOLAK (SETELAH CLIP)";
    fill(200, 40, 40);
  } else {
    status = "DIPOTONG (CLIPPED)";
    fill(16, 150, 105);
  }
  text("Status: " + status, 515, 528);

  // Baris 2: Koordinat hasil clipping pada Window
  fill(45);
  if (hasil != null) {
    text("Hasil Clipping (Window)   : (" + nf(hasil[0], 0, 1) + ", " + nf(hasil[1], 0, 1) +
         ")  ->  (" + nf(hasil[2], 0, 1) + ", " + nf(hasil[3], 0, 1) + ")", 18, 554);
  } else {
    text("Hasil Clipping (Window)   : - (garis berada di luar jendela clipping)", 18, 554);
  }

  // Baris 3: Faktor skala dan hasil pemetaan ke Viewport
  float sx = (vx1 - vx0) / (xmax - xmin);
  float sy = (vy1 - vy0) / (ymax - ymin);
  if (vA != null && vB != null) {
    text("Viewport (Sx=" + nf(sx, 1, 2) + ", Sy=" + nf(sy, 1, 2) + "): (" +
         nf(vA[0], 0, 1) + ", " + nf(vA[1], 0, 1) + ")  ->  (" +
         nf(vB[0], 0, 1) + ", " + nf(vB[1], 0, 1) + ")", 18, 580);
  } else {
    text("Viewport (Sx=" + nf(sx, 1, 2) + ", Sy=" + nf(sy, 1, 2) + "): -", 18, 580);
  }
}

void mousePressed() {
  if (dist(mouseX, mouseY, A[0], A[1]) < RADIUS_DRAG) {
    drag = 0;
  } else if (dist(mouseX, mouseY, B[0], B[1]) < RADIUS_DRAG) {
    drag = 1;
  }
}

void mouseDragged() {
  // Batasi agar titik tetap berada di atas panel informasi
  float mx = constrain(mouseX, 0, width);
  float my = constrain(mouseY, 0, 495);
  if (drag == 0) {
    A[0] = mx;
    A[1] = my;
  } else if (drag == 1) {
    B[0] = mx;
    B[1] = my;
  }
}

void mouseReleased() {
  drag = -1;
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    A[0] = 60;  A[1] = 80;
    B[0] = 650; B[1] = 480;
  }
}
