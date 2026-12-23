// Reconcile: settle invoices in a hash map against payments, and add up what is still owed.
#include <cstdint>
#include <print>
#include <string>
#include <unordered_map>

std::uint64_t mix(std::uint64_t i) {
    std::uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::unordered_map<std::uint64_t, std::uint64_t> unpaid;
    std::uint64_t sent = 0;
    for (; sent < n; sent++) unpaid[mix(sent)] = sent % 1000 + 1;

    std::uint64_t settled = 0, mistaken = 0;
    for (std::uint64_t j = 0; j < 4 * n; j++) {
        if (j % 2 == 0) {
            unpaid[mix(sent)] = sent % 1000 + 1;
            sent++;
        }
        std::uint64_t r = mix(4 * n + j);
        std::uint64_t paid = (r >> 32) % 1000 + 1;
        auto invoice = unpaid.find(mix(r % sent));
        if (invoice == unpaid.end()) {
            mistaken++;
        } else if (invoice->second > paid) {
            invoice->second -= paid;
        } else {
            unpaid.erase(invoice);
            settled++;
        }
    }

    std::uint64_t owing = 0, checksum = 0;
    for (const auto& [number, owed] : unpaid) {
        owing += owed;
        checksum += number * owed;
    }
    std::println("settled {}\nmistaken {}\nunpaid {}\nowing {} {}", settled, mistaken, unpaid.size(), owing, checksum);
}
