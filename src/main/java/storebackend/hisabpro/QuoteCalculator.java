package storebackend.hisabpro;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.Objects;

/** Monetary calculation independent of the shop and HisabDar. */
public final class QuoteCalculator {
    private QuoteCalculator() {}

    public record Line(BigDecimal quantity, BigDecimal unitPrice) {
        public Line {
            Objects.requireNonNull(quantity);
            Objects.requireNonNull(unitPrice);
            if (quantity.signum() <= 0 || unitPrice.signum() < 0)
                throw new IllegalArgumentException("Invalid quantity or price");
        }
        public BigDecimal total() {
            return money(quantity.multiply(unitPrice));
        }
    }

    public record Totals(BigDecimal subtotal, BigDecimal discount, BigDecimal tax, BigDecimal total) {}

    public static Totals calculate(List<Line> lines, BigDecimal discountPercent, BigDecimal taxPercent) {
        validatePercent(discountPercent);
        validatePercent(taxPercent);
        BigDecimal subtotal = lines.stream().map(Line::total)
            .reduce(new BigDecimal("0.00"), BigDecimal::add);
        BigDecimal discount = money(subtotal.multiply(discountPercent).movePointLeft(2));
        BigDecimal net = subtotal.subtract(discount);
        BigDecimal tax = money(net.multiply(taxPercent).movePointLeft(2));
        return new Totals(subtotal, discount, tax, net.add(tax));
    }

    private static void validatePercent(BigDecimal value) {
        Objects.requireNonNull(value);
        if (value.signum() < 0 || value.compareTo(BigDecimal.valueOf(100)) > 0)
            throw new IllegalArgumentException("Percentage outside 0-100");
    }

    private static BigDecimal money(BigDecimal value) {
        return value.setScale(2, RoundingMode.HALF_UP);
    }
}
