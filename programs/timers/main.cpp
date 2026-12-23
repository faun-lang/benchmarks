// Timers: fire the earliest of many timers and set it again, over and over, putting off others as it goes.
#include <cstdint>
#include <print>
#include <set>
#include <string>
#include <utility>
#include <vector>

constexpr std::uint64_t tasks = 50000;

std::uint64_t mix(std::uint64_t i) {
    std::uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::vector<std::uint64_t> due(tasks);
    // Each a time and a task, in order of time and then of task.
    std::set<std::pair<std::uint64_t, std::uint64_t>> timers;
    for (std::uint64_t task = 0; task < tasks; task++) {
        due[task] = mix(task) % 1000000;
        timers.emplace(due[task], task);
    }

    std::uint64_t now = 0, checksum = 0;
    for (std::uint64_t j = 0; j < n; j++) {
        auto [time, task] = *timers.begin();
        timers.erase(timers.begin());
        now = time;
        checksum = checksum * 31 + task;
        due[task] = now + mix(tasks + 2 * j) % 1000000 + 1;
        timers.emplace(due[task], task);

        std::uint64_t s = mix(tasks + 1 + 2 * j);
        std::uint64_t other = (s >> 32) % tasks;
        timers.erase({due[other], other});
        due[other] = now + s % 1000000 + 1;
        timers.emplace(due[other], other);
    }
    std::println("{} {}", now, checksum);
}
