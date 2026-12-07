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

 @Test void constructionTablesExist() {
  for(String table : new String[]{"construction_accounts","construction_projects","construction_contractors","construction_contracts","construction_payments"}) {
   assertEquals(0L,jdbc.queryForObject("select count(*) from "+table,Long.class));
  }
 }
 @Test void emptyRepositoriesWork() {
  assertTrue(projects.findByOwner_IdOrderByIdDesc(-1L).isEmpty());
  assertTrue(contracts.findByProject_IdOrderByIdDesc(-1L).isEmpty());
  assertNull(payments.total(-1L));
 }
}
