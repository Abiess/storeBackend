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
  when(projects.findById(99L)).thenReturn(Optional.empty());
  var controller=new ConstructionController(projects,contractors,contracts,payments,mock(ConstructionAccountRepository.class),mock(ConstructionAttachmentRepository.class),mock(ConstructionAttachmentStorage.class));
  var error=assertThrows(ResponseStatusException.class,()->controller.contractors(user,99L));
  assertEquals(HttpStatus.NOT_FOUND,error.getStatusCode());
  verifyNoInteractions(contractors,contracts,payments);
 }
 @Test void anonymousCannotListProjects() {
  var projects=mock(ConstructionProjectRepository.class);
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),mock(ConstructionContractRepository.class),mock(ConstructionPaymentRepository.class),mock(ConstructionAccountRepository.class),mock(ConstructionAttachmentRepository.class),mock(ConstructionAttachmentStorage.class));
  assertEquals(HttpStatus.UNAUTHORIZED,assertThrows(ResponseStatusException.class,()->controller.list(null)).getStatusCode());
  verifyNoInteractions(projects);
 }
 @Test void cannotDeleteAnotherOwnersPayment() {
  var projects=mock(ConstructionProjectRepository.class);
  var contracts=mock(ConstructionContractRepository.class);
  var payments=mock(ConstructionPaymentRepository.class);
  var user=mock(User.class);
  when(user.getId()).thenReturn(1L);
  when(projects.findById(99L)).thenReturn(Optional.empty());
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),contracts,payments,mock(ConstructionAccountRepository.class),mock(ConstructionAttachmentRepository.class),mock(ConstructionAttachmentStorage.class));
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
  var project=new ConstructionProject();
  project.setOwner(user);
  when(projects.findById(1L)).thenReturn(Optional.of(project));
  var contract=new ConstructionContract();
  when(contracts.findByIdAndProject_Id(2L,1L)).thenReturn(Optional.of(contract));
  when(payments.findByContract_IdOrderByPaidOnDescIdDesc(2L)).thenReturn(java.util.List.of(new ConstructionPayment()));
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),contracts,payments,mock(ConstructionAccountRepository.class),mock(ConstructionAttachmentRepository.class),mock(ConstructionAttachmentStorage.class));
  assertEquals(HttpStatus.CONFLICT,assertThrows(ResponseStatusException.class,
      ()->controller.deleteContract(user,1L,2L)).getStatusCode());
  verify(contracts,never()).delete(any());
 }
 @Test void projectViewerCanReadButCannotEditOrShare() {
  var projects=mock(ConstructionProjectRepository.class);
  var contractors=mock(ConstructionContractorRepository.class);
  var accounts=mock(ConstructionAccountRepository.class);
  var projectOwner=mock(User.class);
  var viewer=mock(User.class);
  when(projectOwner.getId()).thenReturn(1L);
  when(viewer.getId()).thenReturn(2L);
  var project=new ConstructionProject();
  project.setOwner(projectOwner);
  project.getMembers().put(2L, ConstructionProject.Access.VIEW);
  when(projects.findById(3L)).thenReturn(Optional.of(project));
  var controller=new ConstructionController(projects,contractors,mock(ConstructionContractRepository.class),mock(ConstructionPaymentRepository.class),accounts,mock(ConstructionAttachmentRepository.class),mock(ConstructionAttachmentStorage.class));
  assertTrue(controller.contractors(viewer,3L).isEmpty());
  var update=new ConstructionController.ProjectUpdate("Renamed");
  assertEquals(HttpStatus.FORBIDDEN,assertThrows(ResponseStatusException.class,
      ()->controller.updateProject(viewer,3L,update)).getStatusCode());
  var share=new ConstructionController.ShareInput("worker", ConstructionController.ShareAccess.EDIT);
  assertEquals(HttpStatus.NOT_FOUND,assertThrows(ResponseStatusException.class,
      ()->controller.share(viewer,3L,share)).getStatusCode());
  verifyNoInteractions(accounts);
  project.getMembers().put(2L, ConstructionProject.Access.EDIT);
  assertEquals("Renamed",controller.updateProject(viewer,3L,update).name());
 }
 @Test void viewerCanListReceiptsButCannotUploadOrDeleteThem() {
  var projects = mock(ConstructionProjectRepository.class);
  var contracts = mock(ConstructionContractRepository.class);
  var attachments = mock(ConstructionAttachmentRepository.class);
  var owner = mock(User.class);
  var viewer = mock(User.class);
  when(owner.getId()).thenReturn(1L);
  when(viewer.getId()).thenReturn(2L);
  var project = new ConstructionProject();
  project.setOwner(owner);
  project.getMembers().put(2L, ConstructionProject.Access.VIEW);
  when(projects.findById(3L)).thenReturn(Optional.of(project));
  when(contracts.findByIdAndProject_Id(4L, 3L)).thenReturn(Optional.of(new ConstructionContract()));
  var controller = new ConstructionController(projects, mock(ConstructionContractorRepository.class),
      contracts, mock(ConstructionPaymentRepository.class), mock(ConstructionAccountRepository.class), attachments, mock(ConstructionAttachmentStorage.class));

  assertTrue(controller.attachments(viewer, 3L, 4L, null).isEmpty());
  verify(attachments).findByContract_IdAndPayment_IdOrderByIdDesc(4L, null);
  var request = new org.springframework.mock.web.MockHttpServletRequest();
  assertEquals(HttpStatus.FORBIDDEN, assertThrows(ResponseStatusException.class,
      () -> controller.attach(viewer, 3L, 4L, null, "receipt.pdf", request)).getStatusCode());
  assertEquals(HttpStatus.FORBIDDEN, assertThrows(ResponseStatusException.class,
      () -> controller.deleteAttachment(viewer, 3L, 4L, null, 5L)).getStatusCode());

  project.getMembers().remove(2L);
  assertEquals(HttpStatus.NOT_FOUND, assertThrows(ResponseStatusException.class,
      () -> controller.downloadAttachment(viewer, 3L, 4L, null, 5L)).getStatusCode());
  verifyNoMoreInteractions(attachments);
 }

 @Test void receiptMustBelongToTheSelectedPayment() {
  var projects = mock(ConstructionProjectRepository.class);
  var contracts = mock(ConstructionContractRepository.class);
  var payments = mock(ConstructionPaymentRepository.class);
  var attachments = mock(ConstructionAttachmentRepository.class);
  var owner = mock(User.class);
  when(owner.getId()).thenReturn(1L);
  var project = new ConstructionProject();
  project.setOwner(owner);
  when(projects.findById(3L)).thenReturn(Optional.of(project));
  when(contracts.findByIdAndProject_Id(4L, 3L)).thenReturn(Optional.of(new ConstructionContract()));
  when(payments.findByIdAndContract_Id(5L, 4L)).thenReturn(Optional.empty());
  var controller = new ConstructionController(projects, mock(ConstructionContractorRepository.class),
      contracts, payments, mock(ConstructionAccountRepository.class), attachments, mock(ConstructionAttachmentStorage.class));
  assertEquals(HttpStatus.NOT_FOUND, assertThrows(ResponseStatusException.class,
      () -> controller.downloadAttachment(owner, 3L, 4L, 5L, 6L)).getStatusCode());
  verifyNoInteractions(attachments);
 }

 @Test void paymentWithMinioReceiptMustKeepItsAttachmentUntilRemoved() {
  var projects = mock(ConstructionProjectRepository.class);
  var contracts = mock(ConstructionContractRepository.class);
  var payments = mock(ConstructionPaymentRepository.class);
  var attachments = mock(ConstructionAttachmentRepository.class);
  var owner = mock(User.class);
  when(owner.getId()).thenReturn(1L);
  var project = new ConstructionProject();
  project.setOwner(owner);
  when(projects.findById(3L)).thenReturn(Optional.of(project));
  when(contracts.findByIdAndProject_Id(4L, 3L)).thenReturn(Optional.of(new ConstructionContract()));
  when(payments.findByIdAndContract_Id(5L, 4L)).thenReturn(Optional.of(new ConstructionPayment()));
  when(attachments.existsByPayment_Id(5L)).thenReturn(true);
  var controller = new ConstructionController(projects, mock(ConstructionContractorRepository.class),
      contracts, payments, mock(ConstructionAccountRepository.class), attachments,
      mock(ConstructionAttachmentStorage.class));

  assertEquals(HttpStatus.CONFLICT, assertThrows(ResponseStatusException.class,
      () -> controller.deletePayment(owner, 3L, 4L, 5L)).getStatusCode());
  verify(payments, never()).delete(any());
 }
 @Test void expenseProjectsKeepTheirKindAndOlderProjectsDefaultToConstruction() {
  var projects = mock(ConstructionProjectRepository.class);
  var user = mock(User.class);
  when(user.getId()).thenReturn(1L);
  when(projects.save(any(ConstructionProject.class))).thenAnswer(invocation -> invocation.getArgument(0));
  var controller = new ConstructionController(projects, mock(ConstructionContractorRepository.class),
      mock(ConstructionContractRepository.class), mock(ConstructionPaymentRepository.class),
      mock(ConstructionAccountRepository.class), mock(ConstructionAttachmentRepository.class),
      mock(ConstructionAttachmentStorage.class));

  var expense = controller.create(user, new ConstructionController.ProjectInput(
      "Versicherung", "MAD", ConstructionProject.Kind.EXPENSE));
  assertEquals(ConstructionProject.Kind.EXPENSE, expense.kind());
  assertEquals("OWNER", expense.access());
  assertEquals(ConstructionProject.Kind.CONSTRUCTION,
      controller.create(user, new ConstructionController.ProjectInput("Hausbau", "EUR")).kind());
 }
}
