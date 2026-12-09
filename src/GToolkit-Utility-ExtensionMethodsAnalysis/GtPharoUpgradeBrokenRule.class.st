"
Broken: GT code stops working after the upgrade.
- On methods Pharo removed: a GT override that finds no implementation above it any more (#overrideOfRemoved, tested from the overrider); a GT send of a selector nothing implements after the upgrade (#senderOfRemoved, one finding per sender and selector, on the first removed implementor); a GT self or super send that reached the removed method and finds nothing now (#selfSendOfRemoved, #superSendOfRemoved). Lookups resolve aliases: GT code on a renamed class finds the methods of the alias target, so it is Renamed, not Broken.
- On classes: Pharo removed a class without an alias that GT extends, subclasses or references (#extensionOfRemovedClass, #subclassOfRemovedClass, #referenceToRemovedClass); Pharo removed a slot GT code uses, unless GT redeclares it or Pharo moved it up to an ancestor (#referenceToRemovedSlot); Pharo added a class whose name GT already defines (#nameClash).
The compile check adds its own Broken findings (GtPharoUpgradeCompileRule).
"
Class {
	#name : #GtPharoUpgradeBrokenRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #classes }
GtPharoUpgradeBrokenRule >> classImpactsOn: aRow [
	(aRow hasRealChangeOfKind: #removed)
		ifTrue: [ ^ self removedClassImpactsOn: aRow ].
	(aRow hasRealChangeOfKind: #modified)
		ifTrue: [ ^ self removedSlotImpactsOn: aRow ].
	^ self nameClashImpactsOn: aRow
]

{ #category : #classes }
GtPharoUpgradeBrokenRule >> gtDefinesClassOf: aRow [
	^ (aRow recordAt: #gt)
		ifNil: [ false ]
		ifNotNil: [ :aRecord | self table origin isGtPackage: aRecord packageName ]
]

{ #category : #testing }
GtPharoUpgradeBrokenRule >> impactsOn: aRow [
	(aRow hasRealChange and: [ (self isInReplacedPackage: aRow) not ])
		ifFalse: [ ^ #() ].
	^ aRow isMethod
		ifTrue: [ self methodImpactsOn: aRow ]
		ifFalse: [ self classImpactsOn: aRow ]
]

{ #category : #methods }
GtPharoUpgradeBrokenRule >> methodImpactsOn: aRow [
	"A send of a selector nothing implements has the root cause of the compile problem on that selector; a self or super send that no longer finds the method shares the root cause of the compile problem on such a send"

	| senders receiverSends |
	(aRow hasRealChangeOfKind: #removed) ifFalse: [ ^ #() ].
	senders := self senderImpactsOn: aRow.
	senders do: [ :each | each rootCause: 'missing selector ' , aRow selector ].
	receiverSends := (self receiverSendImpactsOn: aRow to: #self)
			, (self receiverSendImpactsOn: aRow to: #super).
	receiverSends
		do: [ :each | each rootCause: 'send of ' , aRow selector , ' not understood' ].
	^ (self overrideImpactsOn: aRow) , senders , receiverSends
]

{ #category : #classes }
GtPharoUpgradeBrokenRule >> nameClashImpactsOn: aRow [
	(self gtDefinesClassOf: aRow) ifFalse: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: #nameClash
			reason: 'Pharo added a class whose name GT already defines in '
					, (aRow recordAt: #gt) packageName}
]

{ #category : #methods }
GtPharoUpgradeBrokenRule >> overrideImpactsOn: aRow [
	"An override that still finds an implementation above it in the new base, for example through an alias, is not broken: Inherited now or Renamed covers it"

	(aRow stateAt: #new) inheritedFrom ifNotNil: [ ^ #() ].
	^ self
		impactsOn: aRow
		rule: #overrideOfRemoved
		relatedTo: ((self table gtOverridersOf: aRow after: #old)
				reject: [ :each | self table overridesSomething: each after: #new ]
				thenCollect: [ :each | each key ])
		reason: 'Pharo removed a method GT code overrides, and nothing above the GT method implements it after the upgrade'
]

{ #category : #methods }
GtPharoUpgradeBrokenRule >> receiverSendImpactsOn: aRow to: aReceiverName [
	(self table isGoneEverywhere: aRow selector) ifTrue: [ ^ #() ].
	^ self
		impactsOn: aRow
		rule: (aReceiverName , 'SendOfRemoved') asSymbol
		relatedTo: (self table gtSendersBrokenByRemovalOf: aRow to: aReceiverName)
		reason: 'Pharo removed a method GT code sends to ' , aReceiverName
				, ', and the receiver''s class no longer understands ' , aRow selector
]

{ #category : #classes }
GtPharoUpgradeBrokenRule >> removedClassImpactsOn: aRow [
	"A removed class whose name stays as an alias is Renamed"

	((self gtDefinesClassOf: aRow) or: [ (aRow stateAt: #new) aliasTarget notNil ])
		ifTrue: [ ^ #() ].
	^ (self
		impactsOn: aRow
		rule: #extensionOfRemovedClass
		relatedTo: ((self table gtChangedMethodsOfClass: aRow key)
				collect: [ :each | each key ])
		reason: 'Pharo removed a class GT extends')
		, (self
				impactsOn: aRow
				rule: #subclassOfRemovedClass
				relatedTo: ((self table gtClassesDefinedOver: aRow key)
						collect: [ :each | each name ])
				reason: 'Pharo removed a class a GT class inherits from')
		, (self
				impactsOn: aRow
				rule: #referenceToRemovedClass
				relatedTo: (self table gtReferencesTo: aRow key)
				reason: 'Pharo removed a class GT code references')
]

{ #category : #classes }
GtPharoUpgradeBrokenRule >> removedSlotImpactsOn: aRow [
	^ (self removedSlotNamesOf: aRow)
		flatCollect: [ :aSlotName | 
			self
				impactsOn: aRow
				rule: #referenceToRemovedSlot
				relatedTo: (self table gtMethodsUsing: aSlotName in: aRow key)
				reason: 'Pharo removed the slot ' , aSlotName , ' that GT code uses' ]
]

{ #category : #classes }
GtPharoUpgradeBrokenRule >> removedSlotNamesOf: aRow [
	"Slots GT declares again in its own redefinition of the class stay, and so do slots Pharo moves up to an ancestor"

	| removed |
	removed := (aRow recordAt: #old) instanceSlotNames
			copyWithoutAll: (aRow recordAt: #new) instanceSlotNames.
	removed := removed
			copyWithoutAll: (self table inheritedSlotNamesOf: aRow key after: #new).
	(aRow entryOfKind: #classRedefinition)
		ifNotNil: [ removed := removed copyWithoutAll: (aRow recordAt: #gt) instanceSlotNames ].
	^ removed
]

{ #category : #accessing }
GtPharoUpgradeBrokenRule >> risk [
	^ #broken
]

{ #category : #rules }
GtPharoUpgradeBrokenRule >> senderImpactsOn: aRow [
	"One finding per GT sender and selector: only the first removed implementor of the selector, by key, carries them"

	(self table isGoneEverywhere: aRow selector) ifFalse: [ ^ #() ].
	(self table isFirstRemovedImplementor: aRow) ifFalse: [ ^ #() ].
	^ self
		impactsOn: aRow
		rule: #senderOfRemoved
		relatedTo: ((self table gtSendersOf: aRow selector)
				reject: [ :each | each = aRow key ])
		reason: 'Pharo removed a method GT code sends, and nothing implements '
				, aRow selector , ' after the upgrade'
]
