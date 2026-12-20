// Mandelbrot: draw the Mandelbrot set as a PBM bitmap, eight pixels to a byte.
#include <iostream>
#include <string>

bool in_set(double cr, double ci) {
    double zr = 0, zi = 0, tr = 0, ti = 0;
    for (int i = 0; i < 50 && tr + ti <= 4; i++) {
        zi = 2 * zr * zi + ci;
        zr = tr - ti + cr;
        tr = zr * zr;
        ti = zi * zi;
    }
    return tr + ti <= 4;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 200;
    std::ios::sync_with_stdio(false);
    std::cout << "P4\n" << n << ' ' << n << '\n';
    for (int y = 0; y < n; y++) {
        double ci = 2.0 * y / n - 1;
        for (int x = 0; x < n; x += 8) {
            unsigned char byte = 0;
            for (int bit = x; bit < x + 8; bit++)
                byte = byte << 1 | (bit < n && in_set(2.0 * bit / n - 1.5, ci));
            std::cout.put(byte);
        }
    }
}
