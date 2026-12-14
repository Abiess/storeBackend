package storebackend.verification;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

public final class VerificationCodes {
    private record Entry(String phone, String hash, Instant expires, int attempts) {}
    public record Challenge(UUID id, String code) {}
    private final Map<UUID, Entry> entries = new HashMap<>();
    private final Map<String, Instant> lastSent = new HashMap<>();
    private final SecureRandom random = new SecureRandom();
    private final BCryptPasswordEncoder encoder = new BCryptPasswordEncoder(8);
    private final Clock clock;
    private Instant nextGlobal = Instant.EPOCH;

    public VerificationCodes(Clock clock) { this.clock = clock; }

    public static String normalizeMoroccan(String raw) {
        if (raw == null || raw.length() > 32) throw new IllegalArgumentException();
        String compact = raw.replaceAll("[ ().-]", "");
        if (compact.matches("0[67][0-9]{8}")) compact = "+212" + compact.substring(1);
        if (!compact.matches("\\+212[67][0-9]{8}")) throw new IllegalArgumentException();
        return compact;
    }

    public synchronized Challenge issue(String phone) {
        Instant now = clock.instant();
        entries.values().removeIf(e -> !now.isBefore(e.expires));
        lastSent.values().removeIf(t -> !now.isBefore(t.plusSeconds(60)));
        if (now.isBefore(nextGlobal) || lastSent.containsKey(phone) || entries.size() >= 100)
            throw new IllegalStateException();
        nextGlobal = now.plusSeconds(2);
        lastSent.put(phone, now);
        entries.values().removeIf(e -> e.phone.equals(phone));
        UUID id = UUID.randomUUID();
        String code = String.format(java.util.Locale.ROOT, "%06d", random.nextInt(1_000_000));
        entries.put(id, new Entry(phone, encoder.encode(code), now.plusSeconds(300), 0));
        return new Challenge(id, code);
    }

    public synchronized void invalidate(UUID id) { entries.remove(id); }

    public synchronized boolean consume(UUID id, String code) {
        Entry e = entries.get(id);
        if (e == null) return false;
        if (!clock.instant().isBefore(e.expires) || e.attempts >= 5) {
            entries.remove(id);
            return false;
        }
        if (code != null && code.matches("[0-9]{6}") && encoder.matches(code, e.hash)) {
            entries.remove(id);
            return true;
        }
        if (e.attempts >= 4) entries.remove(id);
        else entries.put(id, new Entry(e.phone, e.hash, e.expires, e.attempts + 1));
        return false;
    }
}
