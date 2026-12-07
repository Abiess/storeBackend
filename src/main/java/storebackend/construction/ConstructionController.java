package storebackend.construction;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;
import java.math.BigDecimal;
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

 public record ProjectInput(@NotBlank @Size(max=200) String name,@NotNull @Pattern(regexp="MAD|EUR") String currency) {}
 public record ProjectView(Long id,String name,String currency) {}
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
 private ConstructionProject project(User principal,Long id){return projects.findByIdAndOwner_Id(id,owner(principal).getId()).orElseThrow(this::missing);}
 private ProjectView view(ConstructionProject p){return new ProjectView(p.getId(),p.getName(),p.getCurrency());}
 private ContractorView view(ConstructionContractor c){return new ContractorView(c.getId(),c.getName(),c.getPhone(),c.getTrade());}
 private BigDecimal paid(Long id){BigDecimal total=payments.total(id);return total==null?BigDecimal.ZERO:total;}
 private ContractView view(ConstructionContract c){return new ContractView(c.getId(),c.getContractor().getId(),c.getTitle(),ConstructionBalance.calculate(c.getAgreedAmount(),paid(c.getId())));}
 private PaymentView view(ConstructionPayment p){return new PaymentView(p.getId(),p.getAmount(),p.getPaidOn(),p.getMethod(),p.getNote());}
 @GetMapping public List<ProjectView> list(@AuthenticationPrincipal User principal){return projects.findByOwner_IdOrderByIdDesc(owner(principal).getId()).stream().map(this::view).toList();}
 @PostMapping @ResponseStatus(HttpStatus.CREATED)
 public ProjectView create(@AuthenticationPrincipal User principal,@Valid @RequestBody ProjectInput input){
  var p=new ConstructionProject();p.setOwner(owner(principal));p.setName(input.name().trim());p.setCurrency(input.currency());return view(projects.save(p));
 }
 @PutMapping("/{id}")
 public ProjectView updateProject(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ProjectUpdate input){
  var p=project(principal,id);p.setName(input.name().trim());return view(p);
 }
 @GetMapping("/{id}/contractors")
 public List<ContractorView> contractors(@AuthenticationPrincipal User principal,@PathVariable Long id){
  project(principal,id);return contractors.findByProject_IdOrderByIdDesc(id).stream().map(this::view).toList();
 }
 @PostMapping("/{id}/contractors") @ResponseStatus(HttpStatus.CREATED)
 public ContractorView contractor(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ContractorInput input){
  var c=new ConstructionContractor();c.setProject(project(principal,id));c.setName(input.name().trim());c.setPhone(input.phone());c.setTrade(input.trade());return view(contractors.save(c));
 }
 @PutMapping("/{id}/contractors/{contractorId}")
 public ContractorView updateContractor(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractorId,@Valid @RequestBody ContractorInput input){
  project(principal,id);
  var c=contractors.findByIdAndProject_Id(contractorId,id).orElseThrow(this::missing);
  c.setName(input.name().trim());c.setPhone(input.phone());c.setTrade(input.trade());return view(c);
 }
 @GetMapping("/{id}/contracts")
 public List<ContractView> contracts(@AuthenticationPrincipal User principal,@PathVariable Long id){
  project(principal,id);return contracts.findByProject_IdOrderByIdDesc(id).stream().map(this::view).toList();
 }
 @PostMapping("/{id}/contracts") @ResponseStatus(HttpStatus.CREATED)
 public ContractView contract(@AuthenticationPrincipal User principal,@PathVariable Long id,@Valid @RequestBody ContractInput input){
  var p=project(principal,id);var c=new ConstructionContract();c.setProject(p);c.setContractor(contractors.findByIdAndProject_Id(input.contractorId(),id).orElseThrow(this::missing));c.setTitle(input.title().trim());c.setAgreedAmount(input.agreedAmount());return view(contracts.saveAndFlush(c));
 }
 @PutMapping("/{id}/contracts/{contractId}")
 public ContractView updateContract(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId,@Valid @RequestBody ContractInput input){
  project(principal,id);
  var c=contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  if(paid(contractId).compareTo(input.agreedAmount())>0) throw new ResponseStatusException(HttpStatus.CONFLICT,"Contract amount is below payments");
  c.setContractor(contractors.findByIdAndProject_Id(input.contractorId(),id).orElseThrow(this::missing));
  c.setTitle(input.title().trim());c.setAgreedAmount(input.agreedAmount());return view(c);
 }
 @DeleteMapping("/{id}/contracts/{contractId}") @ResponseStatus(HttpStatus.NO_CONTENT)
 public void deleteContract(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId){
  project(principal,id);
  var contract=contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  if(!payments.findByContract_IdOrderByPaidOnDescIdDesc(contractId).isEmpty())
   throw new ResponseStatusException(HttpStatus.CONFLICT,"Delete payments before deleting the contract");
  contracts.delete(contract);
 }
 @GetMapping("/{id}/contracts/{contractId}/payments")
 public List<PaymentView> payments(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId){
  project(principal,id);contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);return payments.findByContract_IdOrderByPaidOnDescIdDesc(contractId).stream().map(this::view).toList();
 }
 @DeleteMapping("/{id}/contracts/{contractId}/payments/{paymentId}") @ResponseStatus(HttpStatus.NO_CONTENT)
 public void deletePayment(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId,@PathVariable Long paymentId){
  project(principal,id);
  contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  var payment=payments.findByIdAndContract_Id(paymentId,contractId).orElseThrow(this::missing);
  payments.delete(payment);
 }
 @PostMapping("/{id}/contracts/{contractId}/payments") @ResponseStatus(HttpStatus.CREATED)
 public PaymentView payment(@AuthenticationPrincipal User principal,@PathVariable Long id,@PathVariable Long contractId,@Valid @RequestBody PaymentInput input){
  project(principal,id);var c=contracts.findByIdAndProject_Id(contractId,id).orElseThrow(this::missing);
  if(paid(contractId).add(input.amount()).compareTo(c.getAgreedAmount())>0) throw new ResponseStatusException(HttpStatus.CONFLICT,"Payment exceeds remaining balance");
  var p=new ConstructionPayment();p.setContract(c);p.setAmount(input.amount());p.setPaidOn(input.paidOn());p.setMethod(input.method());p.setNote(input.note());return view(payments.save(p));
 }
}
