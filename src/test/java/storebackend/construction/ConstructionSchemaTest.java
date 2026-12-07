package storebackend.construction;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.autoconfigure.orm.jpa.DataJpaTest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.junit.jupiter.api.Assertions.*;

@DataJpaTest(properties={
 "spring.jpa.hibernate.ddl-auto=create-drop",
 "spring.sql.init.mode=never",
 "spring.flyway.enabled=false"
})
class ConstructionSchemaTest {
 @Autowired JdbcTemplate jdbc;
 @Autowired ConstructionProjectRepository projects;
 @Autowired ConstructionContractRepository contracts;
 @Autowired ConstructionPaymentRepository payments;
 @Autowired ConstructionAttachmentRepository attachments;

 @Test void constructionTablesExist() {
  for(String table : new String[]{"construction_accounts","construction_projects","construction_contractors","construction_contracts","construction_payments","construction_attachments"}) {
   assertEquals(0L,jdbc.queryForObject("select count(*) from "+table,Long.class));
  }
 }
 @Test void emptyRepositoriesWork() {
  assertTrue(projects.findVisible(-1L).isEmpty());
  assertTrue(contracts.findByProject_IdOrderByIdDesc(-1L).isEmpty());
  assertNull(payments.total(-1L));
  assertTrue(attachments.findByContract_IdAndPayment_IdOrderByIdDesc(-1L, null).isEmpty());
  assertTrue(attachments.findByIdAndContract_IdAndPayment_Id(-1L, -1L, null).isEmpty());
 }
}
