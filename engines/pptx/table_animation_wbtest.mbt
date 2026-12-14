///|
test "captured p:timing delay and duration map into MoAnimation" {
  let qname = fn(name : String) -> @xml.QName {
    @xml.QName::new(@oxml.presentation_ns, name)
  }
  let ctn = @xml.XmlElement::new(
    qname("cTn"),
    [
      (qname("presetClass"), "entr"),
      (qname("nodeType"), "afterEffect"),
      (qname("dur"), "400"),
    ],
    [
      @xml.Element(
        @xml.XmlElement::new(qname("childTnLst"), [], [
          @xml.Element(
            @xml.XmlElement::new(
              qname("animEffect"),
              [(qname("filter"), "fade")],
              [],
            ),
          ),
        ]),
      ),
    ],
  )
  let timing = @xml.XmlElement::new(qname("timing"), [], [
    @xml.Element(
      @xml.XmlElement::new(qname("par"), [(qname("delay"), "250")], [
        @xml.Element(ctn),
        @xml.Element(
          @xml.XmlElement::new(qname("childTnLst"), [], [
            @xml.Element(
              @xml.XmlElement::new(qname("spTgt"), [(qname("spid"), "2")], []),
            ),
          ]),
        ),
      ]),
    ),
  ])
  let (animations, diagnostic) = timing_animations(timing)
  match diagnostic {
    None => ()
    Some(message) => fail("unexpected diagnostic: " + message)
  }
  inspect(animations.length(), content="1")
  let animation = animations[0]
  inspect(animation.target_shape_id, content="2")
  inspect(animation.start is AfterPrevious, content="true")
  inspect(animation.effect is MoAnimEffect::Fade, content="true")
  inspect(animation.duration_ms, content="400")
  inspect(animation.delay_ms, content="250")
}
