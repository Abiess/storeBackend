package storebackend.construction;
import com.fasterxml.jackson.annotation.JsonProperty;
import java.math.BigDecimal;
import java.util.Objects;
public record ConstructionBalance(BigDecimal agreed, BigDecimal paid, BigDecimal remaining) {
 @JsonProperty public String agreedDecimal() { return agreed.toPlainString(); }
 @JsonProperty public String paidDecimal() { return paid.toPlainString(); }
 @JsonProperty public String remainingDecimal() { return remaining.toPlainString(); }

 public static ConstructionBalance calculate(BigDecimal agreed, BigDecimal paid) {
  Objects.requireNonNull(agreed);
  Objects.requireNonNull(paid);
  if (agreed.signum()<0 || paid.signum()<0) throw new IllegalArgumentException("Negative amounts");
  return new ConstructionBalance(agreed, paid, agreed.subtract(paid));
 }
}
