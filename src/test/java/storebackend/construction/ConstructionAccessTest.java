package storebackend.construction;

import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import storebackend.entity.User;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class ConstructionAccessTest {
 @Test void foreignProjectCannotBeRead() {
  var projects=mock(ConstructionProjectRepository.class);
  var contractors=mock(ConstructionContractorRepository.class);
  var contracts=mock(ConstructionContractRepository.class);
  var payments=mock(ConstructionPaymentRepository.class);
  var user=mock(User.class);
  when(user.getId()).thenReturn(1L);
  when(projects.findByIdAndOwner_Id(99L,1L)).thenReturn(Optional.empty());
  var controller=new ConstructionController(projects,contractors,contracts,payments);
  var error=assertThrows(ResponseStatusException.class,()->controller.contractors(user,99L));
  assertEquals(HttpStatus.NOT_FOUND,error.getStatusCode());
  verifyNoInteractions(contractors,contracts,payments);
 }
 @Test void anonymousCannotListProjects() {
  var projects=mock(ConstructionProjectRepository.class);
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),mock(ConstructionContractRepository.class),mock(ConstructionPaymentRepository.class));
  assertEquals(HttpStatus.UNAUTHORIZED,assertThrows(ResponseStatusException.class,()->controller.list(null)).getStatusCode());
  verifyNoInteractions(projects);
 }
 @Test void cannotDeleteAnotherOwnersPayment() {
  var projects=mock(ConstructionProjectRepository.class);
  var contracts=mock(ConstructionContractRepository.class);
  var payments=mock(ConstructionPaymentRepository.class);
  var user=mock(User.class);
  when(user.getId()).thenReturn(1L);
  when(projects.findByIdAndOwner_Id(99L,1L)).thenReturn(Optional.empty());
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),contracts,payments);
  assertEquals(HttpStatus.NOT_FOUND,assertThrows(ResponseStatusException.class,
      ()->controller.deletePayment(user,99L,2L,3L)).getStatusCode());
  verifyNoInteractions(contracts,payments);
 }
 @Test void cannotDeleteContractWithPayments() {
  var projects=mock(ConstructionProjectRepository.class);
  var contracts=mock(ConstructionContractRepository.class);
  var payments=mock(ConstructionPaymentRepository.class);
  var user=mock(User.class);
  when(user.getId()).thenReturn(1L);
  when(projects.findByIdAndOwner_Id(1L,1L)).thenReturn(Optional.of(new ConstructionProject()));
  var contract=new ConstructionContract();
  when(contracts.findByIdAndProject_Id(2L,1L)).thenReturn(Optional.of(contract));
  when(payments.findByContract_IdOrderByPaidOnDescIdDesc(2L)).thenReturn(java.util.List.of(new ConstructionPayment()));
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),contracts,payments);
  assertEquals(HttpStatus.CONFLICT,assertThrows(ResponseStatusException.class,
      ()->controller.deleteContract(user,1L,2L)).getStatusCode());
  verify(contracts,never()).delete(any());
 }
}
