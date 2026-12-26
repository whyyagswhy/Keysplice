# Add clocks in a disposable copy of Decoder.swift. See HoldProbe.md.
# Measure the time inside Bank.store, after any scaling and timestamp expansion.
{ print }
/let suggestions = bank.field.suggestions\(\)/ {
    print "        let times = bank.times.sorted()"
    print "        print(\"stage\", url.lastPathComponent,"
    print "              \"store_ms\", Double(bank.times.reduce(0,+)) / 1e6,"
    print "              \"storeCPU_ms\", Double(bank.cpu) / 1e6,"
    print "              \"held_ms\", Double(bank.held) / 1e6,"
    print "              \"p50us\", Double(times[times.count / 2]) / 1e3,"
    print "              \"p95us\", Double(times[(times.count * 95) / 100]) / 1e3)"
    report++
}
/var stored = 0/ {
    print "    var times = [UInt64]()"
    print "    var cpu = UInt64(0)"
    print "    var held = UInt64(0)"
    counters++
}
/private mutating func store\(_ data: UnsafeMutableRawPointer\) throws \{/ {
    print "        let start = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)"
    print "        let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)"
    print "        defer {"
    print "            let end = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) - start"
    print "            cpu += clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - c"
    print "            times.append(end)"
    print "            if frames.last?.byteCount == 0 { held += end }"
    print "        }"
    timers++
}
END {
    if (report != 1 || counters != 1 || timers != 1) {
        print "Expected exactly one decoder, counter and store method" > "/dev/stderr"
        exit 1
    }
}
