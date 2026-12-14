package storebackend.verification;

import java.time.*;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class VerificationCodesTest {
    private static final String PHONE = "+212612345678";

    @Test void normalizesMoroccanMobile() {
        assertEquals(PHONE, VerificationCodes.normalizeMoroccan("06 12 34 56 78"));
        assertEquals(PHONE, VerificationCodes.normalizeMoroccan(PHONE));
        assertThrows(IllegalArgumentException.class, () -> VerificationCodes.normalizeMoroccan("+491234567890"));
    }

    @Test void consumeIsSingleUseAndSendIsThrottled() {
        var codes = new VerificationCodes(Clock.systemUTC());
        var issued = codes.issue(PHONE);
        assertThrows(IllegalStateException.class, () -> codes.issue(PHONE));
        assertTrue(codes.consume(issued.id(), issued.code()));
        assertFalse(codes.consume(issued.id(), issued.code()));
    }

    @Test void invalidAttemptsInvalidateTheCode() {
        var codes = new VerificationCodes(Clock.systemUTC());
        var issued = codes.issue(PHONE);
        String wrong = "123456".equals(issued.code()) ? "123457" : "123456";
        for (int i = 0; i < 5; i++) assertFalse(codes.consume(issued.id(), wrong));
        assertFalse(codes.consume(issued.id(), issued.code()));
    }

    @Test void expiryAndResendInvalidateEarlierCode() {
        class AdjustableClock extends Clock {
            Instant now = Instant.parse("2026-01-01T00:00:00Z");
            public ZoneId getZone() { return ZoneOffset.UTC; }
            public Clock withZone(ZoneId zone) { return Clock.fixed(now, zone); }
            public Instant instant() { return now; }
        }
        var clock = new AdjustableClock();
        var codes = new VerificationCodes(clock);
        var first = codes.issue(PHONE);
        clock.now = clock.now.plusSeconds(60);
        var second = codes.issue(PHONE);
        assertFalse(codes.consume(first.id(), first.code()));
        clock.now = clock.now.plusSeconds(300);
        assertFalse(codes.consume(second.id(), second.code()));
    }
}
