package storebackend.construction;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.RequiredArgsConstructor;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;
import java.io.IOException;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/construction/projects")
@RequiredArgsConstructor
@Transactional
public class ConstructionController {
 private final ConstructionProjectRepository projects;
 private final ConstructionContractorRepository contractors;
 private final ConstructionContractRepository contracts;
 private final ConstructionPaymentRepository payments;

 public record ProjectInput(@NotBlank @Size(max=200) String name,@NotNull @Pattern(regexp="MAD|EUR") String currency, ConstructionProject.Kind kind) {
  public ProjectInput(String name, String currency) { this(name, currency, null); }
 }
 private final ConstructionAccountRepository accounts;
 private final ConstructionAttachmentRepository attachments;
 private final ConstructionAttachmentStorage attachmentStorage;

 private static final String ATTACHMENTS = "/{id}/contracts/{contractId}/attachments";
 private static final int MAX_ATTACHMENT_BYTES = 5 * 1024 * 1024;

 public record AttachmentView(Long id, String name, String mediaType) {}

 @GetMapping(ATTACHMENTS)
 public List<AttachmentView> attachments(@AuthenticationPrincipal User principal, @PathVariable Long id,
     @PathVariable Long contractId, @RequestParam(required = false) Long paymentId) {
  project(principal, id, false);
  attachmentContract(id, contractId, paymentId);
  return attachments.findByContract_IdAndPayment_IdOrderByIdDesc(contractId, paymentId).stream()
      .map(file -> new AttachmentView(file.getId(), file.getName(), file.getMediaType())).toList();
 }

 @PostMapping(path = ATTACHMENTS, consumes = MediaType.APPLICATION_OCTET_STREAM_VALUE)
 @ResponseStatus(HttpStatus.CREATED)
 public void attach(@AuthenticationPrincipal User principal, @PathVariable Long id,
     @PathVariable Long contractId, @RequestParam(required = false) Long paymentId,
     @RequestParam String name, HttpServletRequest request) throws IOException {
  project(principal, id, true);
  var contract = contracts.findByIdAndProject_Id(contractId, id).orElseThrow(this::missing);
  var payment = paymentId == null ? null : payments.findByIdAndContract_Id(paymentId, contractId)
      .orElseThrow(this::missing);
  String filename = name.strip();
  if (filename.isEmpty() || filename.length() > 200 ||
      filename.chars().anyMatch(c -> Character.isISOControl(c) || c == '/' || c == 92)) {
   throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid attachment name");
  }
  if (request.getContentLengthLong() > MAX_ATTACHMENT_BYTES) {
   throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE);
  }
  byte[] bytes = request.getInputStream().readNBytes(MAX_ATTACHMENT_BYTES + 1);
  if (bytes.length > MAX_ATTACHMENT_BYTES) {
   throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE);
  }
  var attachment = new ConstructionAttachment();
  attachment.setContract(contract);
  attachment.setPayment(payment);
  attachment.setName(filename);
  attachment.setMediaType(attachmentMediaType(bytes));
  attachment.setContent(new byte[0]);
  attachment.setObjectKey(attachmentStorage.upload(bytes, attachment.getMediaType()));
  attachments.save(attachment);
 }

 @GetMapping(ATTACHMENTS + "/{attachmentId}")
 public ResponseEntity<byte[]> downloadAttachment(@AuthenticationPrincipal User principal, @PathVariable Long id,
     @PathVariable Long contractId, @RequestParam(required = false) Long paymentId, @PathVariable Long attachmentId) {
  project(principal, id, false);
  attachmentContract(id, contractId, paymentId);
  var file = attachments.findByIdAndContract_IdAndPayment_Id(attachmentId, contractId, paymentId)
      .orElseThrow(this::missing);
  return ResponseEntity.ok().cacheControl(CacheControl.noStore())
      .contentType(MediaType.parseMediaType(file.getMediaType()))
      .header("X-Content-Type-Options", "nosniff")
      .headers(headers -> headers.setContentDisposition(
          ContentDisposition.attachment().filename(file.getName(), StandardCharsets.UTF_8).build()))
      .body(attachmentStorage.read(file));
 }

 @DeleteMapping(ATTACHMENTS + "/{attachmentId}")
 @ResponseStatus(HttpStatus.NO_CONTENT)
 public void deleteAttachment(@AuthenticationPrincipal User principal, @PathVariable Long id,
     @PathVariable Long contractId, @RequestParam(required = false) Long paymentId, @PathVariable Long attachmentId) {
  project(principal, id, true);
  attachmentContract(id, contractId, paymentId);
  var file = attachments.findByIdAndContract_IdAndPayment_Id(attachmentId, contractId, paymentId)
      .orElseThrow(this::missing);
  attachments.delete(file);
  attachmentStorage.deleteAfterCommit(file.getObjectKey());
 }

 private void attachmentContract(Long id, Long contractId, Long paymentId) {
  contracts.findByIdAndProject_Id(contractId, id).orElseThrow(this::missing);
  if (paymentId != null) payments.findByIdAndContract_Id(paymentId, contractId).orElseThrow(this::missing);
 }

 private static String attachmentMediaType(byte[] content) {
  if (startsWith(content, '%', 'P', 'D', 'F', '-')) return MediaType.APPLICATION_PDF_VALUE;
  if (startsWith(content, 0xff, 0xd8, 0xff)) return MediaType.IMAGE_JPEG_VALUE;
  if (startsWith(content, 0x89, 'P', 'N', 'G', 0x0d, 0x0a, 0x1a, 0x0a)) return MediaType.IMAGE_PNG_VALUE;
  throw new ResponseStatusException(HttpStatus.UNSUPPORTED_MEDIA_TYPE, "Use PDF, JPEG or PNG");
 }

 private static boolean startsWith(byte[] content, int... signature) {
  if (content.length < signature.length) return false;
  for (int i = 0; i < signature.length; i++) {
   if (Byte.toUnsignedInt(content[i]) != signature[i]) return false;
  }
  return true;
 }

 public enum ShareAccess { VIEW, EDIT, REMOVE }
 public record ShareInput(@NotBlank @Size(max=40) String username, @NotNull ShareAccess access) {}
 public record ShareView(String username, ConstructionProject.Access access) {}
 public record ProjectView(Long id,String name,String currency,String access,ConstructionProject.Kind kind) {}
 public record ProjectUpdate(@NotBlank @Size(max=200) String name) {}
 public record ContractorInput(@NotBlank @Size(max=200) String name,@Size(max=40) String phone,@Size(max=100) String trade) {}
 public record ContractorView(Long id,String name,String phone,String trade) {}
 public record ContractInput(@NotNull Long contractorId,@NotBlank @Size(max=200) String title,@NotNull @DecimalMin("0.00") @Digits(integer=17,fraction=2) BigDecimal agreedAmount) {}
 public record ContractView(Long id,Long contractorId,String title,ConstructionBalance balance) {}
 public record PaymentInput(@NotNull @DecimalMin("0.01") @Digits(integer=17,fraction=2) BigDecimal amount,@NotNull @PastOrPresent LocalDate paidOn,@NotNull ConstructionPayment.Method method,@Size(max=500) String note) {}
 public record PaymentView(Long id,BigDecimal amount,LocalDate paidOn,ConstructionPayment.Method method,String note) {
  @JsonProperty public String amountDecimal() { return amount.toPlainString(); }
 }

 private User owner(User principal) {
  if(principal==null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
  return principal;
 }
 private ResponseStatusException missing(){return new ResponseStatusException(HttpStatus.NOT_FOUND);}
 private ConstructionProject project(User principal, Long id, boolean write) {
  Long userId = owner(principal).getId();
  var project = projects.findById(id).orElseThrow(this::missing);
  if (project.getOwner().getId().equals(userId)) return project;
  var access = project.getMembers().get(userId);
  if (access == null) throw missing();
  if (write && access != ConstructionProject.Access.EDIT) throw new ResponseStatusException(HttpStatus.FORBIDDEN);
  return project;
 }
 private ProjectView view(ConstructionProject p, Long userId) {
  String access = p.getOwner().getId().equals(userId) ? "OWNER" : p.getMembers().get(userId).name();
  return new ProjectView(p.getId(), p.getName(), p.getCurrency(), access, p.effectiveKind());
 }
 @GetMapping("/{id}/shares")
 public List<ShareView> shares(@AuthenticationPrincipal User principal,@PathVariable Long id) {
  var project = projects.findByIdAndOwner_Id(id, owner(principal).getId()).orElseThrow(this::missing);
  if (project.getMembers().isEmpty()) return List.of();
  return accounts.findByOwner_IdInOrderByUsername(project.getMembers().keySet()).stream()
      .map(account -> new ShareView(account.getUsername(), project.getMembers().get(account.getOwner().getId()))).toList();
 }
 @PutMapping("/{id}/shares") @ResponseStatus(HttpStatus.NO_CONTENT)
 public void share(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ShareInput input) {
  Long ownerId = owner(principal).getId();
  var project = projects.lockOwned(id, ownerId).orElseThrow(this::missing);
  var account = accounts.findByUsername(input.username().trim().toLowerCase(java.util.Locale.ROOT)).orElseThrow(this::missing);
  Long userId = account.getOwner().getId();
  if (ownerId.equals(userId)) throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
  switch (input.access()) {
   case VIEW -> project.getMembers().put(userId, ConstructionProject.Access.VIEW);
   case EDIT -> project.getMembers().put(userId, ConstructionProject.Access.EDIT);
   case REMOVE -> project.getMembers().remove(userId);
  }
 }
 private ContractorView view(ConstructionContractor c){return new ContractorView(c.getId(),c.getName(),c.getPhone(),c.getTrade());}
 private BigDecimal paid(Long id){BigDecimal total=payments.total(id);return total==null?BigDecimal.ZERO:total;}
 private ContractView view(ConstructionContract c){return new ContractView(c.getId(),c.getContractor().getId(),c.getTitle(),ConstructionBalance.calculate(c.getAgreedAmount(),paid(c.getId())));}
 private PaymentView view(ConstructionPayment p){return new PaymentView(p.getId(),p.getAmount(),p.getPaidOn(),p.getMethod(),p.getNote());}
 @GetMapping public List<ProjectView> list(@AuthenticationPrincipal User principal){Long userId=owner(principal).getId();return projects.findVisible(userId).stream().map(p->view(p,userId)).toList();}
 @PostMapping @ResponseStatus(HttpStatus.CREATED)
 public ProjectView create(@AuthenticationPrincipal User principal,@Valid @RequestBody ProjectInput input){
  var p=new ConstructionProject();p.setOwner(owner(principal));p.setName(input.name().trim());p.setCurrency(input.currency());p.setKind(input.kind());return view(projects.save(p),p.getOwner().getId());
 }
 @PutMapping("/{id}")
 public ProjectView updateProject(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ProjectUpdate input){
  var p=project(principal,id,true);p.setName(input.name().trim());return view(p,owner(principal).getId());
 }
 @GetMapping("/{id}/contractors")
 public List<ContractorView> contractors(@AuthenticationPrincipal User principal,@PathVariable Long id){
  project(principal,id,false);return contractors.findByProject_IdOrderByIdDesc(id).stream().map(this::view).toList();
 }
 @PostMapping("/{id}/contractors") @ResponseStatus(HttpStatus.CREATED)
 public ContractorView contractor(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ContractorInput input){
  var c=new ConstructionContractor();c.setProject(project(principal,id,true));c.setName(input.name().trim());c.setPhone(input.phone());c.setTrade(input.trade());return view(contractors.save(c));
 }
 @PutMapping("/{id}/contractors/{contractorId}")
 public ContractorView updateContractor(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractorId,@Valid @RequestBody ContractorInput input){
  project(principal,id,true);
  var c=contractors.findByIdAndProject_Id(contractorId,id).orElseThrow(this::missing);
  c.setName(input.name().trim());c.setPhone(input.phone());c.setTrade(input.trade());return view(c);
 }
 @GetMapping("/{id}/contracts")
 public List<ContractView> contracts(@AuthenticationPrincipal User principal,@PathVariable Long id){
  project(principal,id,false);return contracts.findByProject_IdOrderByIdDesc(id).stream().map(this::view).toList();
 }
 @PostMapping("/{id}/contracts") @ResponseStatus(HttpStatus.CREATED)
 public ContractView contract(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ContractInput input){
  var p=project(principal,id,true);var c=new ConstructionContract();c.setProject(p);c.setContractor(contractors.findByIdAndProject_Id(input.contractorId(),id).orElseThrow(this::missing));c.setTitle(input.title().trim());c.setAgreedAmount(input.agreedAmount());return view(contracts.saveAndFlush(c));
 }
 @PutMapping("/{id}/contracts/{contractId}")
 public ContractView updateContract(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId,@Valid @RequestBody ContractInput input){
  project(principal,id,true);
  var c=contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  if(paid(contractId).compareTo(input.agreedAmount())>0) throw new ResponseStatusException(HttpStatus.CONFLICT,"Contract amount is below payments");
  c.setContractor(contractors.findByIdAndProject_Id(input.contractorId(),id).orElseThrow(this::missing));
  c.setTitle(input.title().trim());c.setAgreedAmount(input.agreedAmount());return view(c);
 }
 @DeleteMapping("/{id}/contracts/{contractId}") @ResponseStatus(HttpStatus.NO_CONTENT)
 public void deleteContract(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId){
  project(principal,id,true);
  var contract=contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  if(!payments.findByContract_IdOrderByPaidOnDescIdDesc(contractId).isEmpty())
   throw new ResponseStatusException(HttpStatus.CONFLICT,"Delete payments before deleting the contract");
  if(attachments.existsByContract_Id(contractId))
   throw new ResponseStatusException(HttpStatus.CONFLICT,"Delete attachments before deleting the contract");
  contracts.delete(contract);
 }
 @GetMapping("/{id}/contracts/{contractId}/payments")
 public List<PaymentView> payments(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId){
  project(principal,id,false);contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);return payments.findByContract_IdOrderByPaidOnDescIdDesc(contractId).stream().map(this::view).toList();
 }
 @DeleteMapping("/{id}/contracts/{contractId}/payments/{paymentId}") @ResponseStatus(HttpStatus.NO_CONTENT)
 public void deletePayment(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId,@PathVariable Long paymentId){
  project(principal,id,true);
  contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  var payment=payments.findByIdAndContract_Id(paymentId,contractId).orElseThrow(this::missing);
  if(attachments.existsByPayment_Id(paymentId))
   throw new ResponseStatusException(HttpStatus.CONFLICT,"Delete attachments before deleting the payment");
  payments.delete(payment);
 }
 @PostMapping("/{id}/contracts/{contractId}/payments") @ResponseStatus(HttpStatus.CREATED)
 public PaymentView payment(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId,@Valid @RequestBody PaymentInput input){
  project(principal,id,true);var c=contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  if(paid(contractId).add(input.amount()).compareTo(c.getAgreedAmount())>0) throw new ResponseStatusException(HttpStatus.CONFLICT,"Payment exceeds remaining balance");
  var p=new ConstructionPayment();p.setContract(c);p.setAmount(input.amount());p.setPaidOn(input.paidOn());p.setMethod(input.method());p.setNote(input.note());return view(payments.save(p));
 }
}
