import Foundation
import Testing

@testable import generate

/// The committed pages, with `old` on the page at `page` replaced by `new`; `old` must be there once.
private func inputs(
  replacing old: String, with new: String, on page: WritableKeyPath<Inputs, String>
) throws -> Inputs {
  var inputs = try Inputs(root: packageRoot)
  let text = inputs[keyPath: page]
  try #require(text.components(separatedBy: old).count == 2, "\(old) is not on the page once")
  inputs[keyPath: page] = text.replacingOccurrences(of: old, with: new)
  return inputs
}

/// `p`'s children cell in indices.html's elements table.
private let pChildren =
  "<a href=dom.html#phrasing-content-2 id=elements-3:phrasing-content-2-89>phrasing</a>"

@Test func anElementWhoseChildrenNameElementsWithoutAStructureIsLeftOut() throws {
  let spec = try Spec(inputs(replacing: pChildren, with: "<code>li</code>", on: \.indices))
  #expect(!spec.elements.contains { $0.name == "p" })
  #expect(
    spec.unmapped.map { "\($0.name): \($0.reason)" }.contains(
      #"p: children "li" name element kinds: give it a Structure"#))
}

@Test func anElementWhoseChildrenAreNoCategoryIsLeftOut() throws {
  let spec = try Spec(inputs(replacing: pChildren, with: "comments", on: \.indices))
  #expect(!spec.elements.contains { $0.name == "p" })
  #expect(
    spec.unmapped.map { "\($0.name): \($0.reason)" }.contains(
      #"p: children "comments" map to no category"#))
}

@Test func anEmittedAttributeNoTypeOfItsElementTakesStopsTheGenerator() throws {
  let sourceType =
    "<code id=elements-3:attr-source-type><a href=embedded-content.html#attr-source-type>type</a></code>;"
  let changed = try inputs(
    replacing: sourceType, with: "<code>href</code>; " + sourceType, on: \.indices)
  let error = #expect(throws: SpecError.self) { try Spec(changed) }
  #expect(
    error?.description
      == "source's href is emitted, but no type of source takes it: name its fix in Spec.refused")
}

@Test func anAdditionGomponentsNowHasStopsTheGenerator() throws {
  var inputs = try Inputs(root: packageRoot)
  inputs.gomponentsAttributes += #"g.Attr("command") g.Attr("commandfor")"#
  let error = #expect(throws: SpecError.self) { try generate(inputs) }
  #expect(
    error?.description
      == "Sources/generate/Additions.swift: attribute command: gomponents has it: remove the addition; attribute commandfor: gomponents has it: remove the addition"
  )
}

@Test func twoKeywordListsOneEnumWouldNameStopTheGenerator() throws {
  var spec = try Spec(Inputs(root: packageRoot))
  spec.elements.append(
    Element(
      name: "x", description: "", categories: [], children: .nothing,
      attributes: [
        Attribute(name: "dir", kind: .keyword(["up", "down"]), isRequired: false, enumName: "Dir")
      ], globalOverrides: [:], structure: nil, parents: [],
      allowance: ARIAAllowance(allowsARIA: false, allowsRole: false), refusedAttributes: []))
  let error = #expect(throws: SpecError.self) { try Emitter(spec: spec) }
  #expect(
    error?.description
      == #"two keyword lists would be named ["Dir"]: extend decision 16's naming"#)
}

/// An event handler is neither typed nor refused, even once gomponents writes it.
@Test func anEventHandlerIsNeitherTypedNorRefused() throws {
  var inputs = try Inputs(root: packageRoot)
  inputs.gomponentsAttributes += #"g.Attr("onafterprint")"#
  let body = try #require(try Spec(inputs).elements.first { $0.name == "body" })
  #expect(!body.attributes.contains { $0.name == "onafterprint" })
  #expect(!body.refusedAttributes.contains { $0.name == "onafterprint" })
}
