"
Indirect: a changed or added Pharo method sends a selector that GT replaces. Selectors in the analyzer's ignore list, and selectors with more implementors in the new base than its limit, are skipped. The root cause is the GT patch (""changed callers of the GT patch X""): the porter re-checks one patch against all its changed callers.
"
Class {
	#name : #GtPharoUpgradeIndirectRule,
	#superclass : #GtPharoUpgradeRule,
	#instVars : [
		'replacingEntries'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeIndirectRule >> calleesOf: aRow [
	^ (self selectorsSentBy: ((analyzer imageAt: #new) sourceAt: aRow key))
		flatCollect: [ :each | self replacingEntriesOf: each ]
]

{ #category : #testing }
GtPharoUpgradeIndirectRule >> impactsOn: aRow [
	"One root cause per GT patch: the porter re-checks the patch against all its changed callers at once"

	(aRow isMethod and: [ aRow hasRealChangeOfKind: #(#modified #added) ])
		ifFalse: [ ^ #() ].
	^ (self calleesOf: aRow)
		collect: [ :each | 
			(self
				impactOn: aRow
				rule: #indirect
				related: each key
				reason: 'The changed Pharo method sends #' , each gtRecord selector
						, ', which GT replaces in ' , each key)
				rootCause: 'changed callers of the GT patch ' , each key;
				yourself ]
]

{ #category : #accessing }
GtPharoUpgradeIndirectRule >> replacingEntriesOf: aSelector [
	replacingEntries
		ifNil: [ replacingEntries := Dictionary new.
			(self table footprint entries
				select: [ :each | #(#replacement #inPlaceModification) includes: each kind ])
				do: [ :each | 
					(replacingEntries
						at: each gtRecord selector
						ifAbsentPut: [ OrderedCollection new ]) add: each ] ].
	^ replacingEntries at: aSelector ifAbsent: [ #() ]
]

{ #category : #accessing }
GtPharoUpgradeIndirectRule >> risk [
	^ #indirect
]

{ #category : #accessing }
GtPharoUpgradeIndirectRule >> selectorsSentBy: aSourceOrNil [
	aSourceOrNil ifNil: [ ^ #() ].
	^ ([ (RBParser parseMethod: aSourceOrNil) sentMessages ] on: Error do: [ #() ])
		reject: [ :each | analyzer isIgnoredForIndirect: each ]
]
