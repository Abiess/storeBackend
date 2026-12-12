package storebackend.hisabpro;

import java.math.BigDecimal;
import java.util.List;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class QuoteCalculatorTest {
    private static BigDecimal n(String value) { return new BigDecimal(value); }

    @Test void calculatesDiscountAndTax() {
        var result = QuoteCalculator.calculate(List.of(
            new QuoteCalculator.Line(n("2.5"), n("40")),
            new QuoteCalculator.Line(n("1"), n("100"))
        ), n("10"), n("20"));
        assertEquals(n("200.00"), result.subtotal());
        assertEquals(n("20.00"), result.discount());
        assertEquals(n("36.00"), result.tax());
        assertEquals(n("216.00"), result.total());
    }

    @Test void roundsLineAmounts() {
        assertEquals(n("1.01"), new QuoteCalculator.Line(n("1"), n("1.005")).total());
    }

    @Test void rejectsNegativePriceAndInvalidDiscount() {
        assertThrows(IllegalArgumentException.class, () -> new QuoteCalculator.Line(n("1"), n("-1")));
        assertThrows(IllegalArgumentException.class, () -> QuoteCalculator.calculate(List.of(), n("101"), n("0")));
    }
}
