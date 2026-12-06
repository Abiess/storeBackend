package storebackend.construction;

import org.junit.jupiter.api.Test;
import java.math.BigDecimal;
import static org.junit.jupiter.api.Assertions.*;

class ConstructionBalanceTest {
 @Test void partialPayment() {
  var balance = ConstructionBalance.calculate(new BigDecimal("25000.00"), new BigDecimal("10000.00"));
  assertEquals(new BigDecimal("15000.00"), balance.remaining());
 }
 @Test void fullyPaid() {
  assertEquals(0, ConstructionBalance.calculate(new BigDecimal("100.00"), new BigDecimal("100.00")).remaining().signum());
 }
 @Test void exactDecimalArithmetic() {
  assertEquals(new BigDecimal("0.20"), ConstructionBalance.calculate(new BigDecimal("0.30"), new BigDecimal("0.10")).remaining());
 }
 @Test void negativePaymentRejected() {
  assertThrows(IllegalArgumentException.class, () -> ConstructionBalance.calculate(BigDecimal.TEN, BigDecimal.ONE.negate()));
 }
}
