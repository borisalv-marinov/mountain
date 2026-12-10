// Harmless marker used by the VM test (tests/vm/guardian.sh): proves the scanner finds a rule hit and the quarantine works.
// It matches only this exact text, which no real program contains.
rule mountain_guardian_selftest
{
    strings:
        $a = "MOUNTAIN-GUARDIAN-SELFTEST-5f3a9c1e"
    condition:
        $a
}
