"
Deprecated: Pharo moved a method into a Deprecated* package. A GT patch of it brings back a non-deprecated body (#patchOfDeprecated); GT code that sends a selector whose every implementor is now deprecated will break when Pharo drops them (#sendOfDeprecated).
"
Class {
	#name : #GtPharoUpgradeDeprecatedRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeDeprecatedRule >> impactsOn: aRow [
	(aRow isMethod and: [ self isNewlyDeprecated: aRow ]) ifFalse: [ ^ #() ].
	^ (self patchImpactsOn: aRow) , (self senderImpactsOn: aRow)
]

{ #category : #testing }
GtPharoUpgradeDeprecatedRule >> isNewlyDeprecated: aRow [
	^ aRow change notNil
		and: [ (aRow stateAt: #new) isDeprecated
				and: [ (aRow stateAt: #old) isDeprecated not ] ]
]

{ #category : #impacts }
GtPharoUpgradeDeprecatedRule >> patchImpactsOn: aRow [
	(aRow entryOfKind: #(#replacement #inPlaceModification)) ifNil: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: #patchOfDeprecated
			reason: 'Pharo moved this method to ' , (aRow stateAt: #new) packageName
					, ': GT''s patch brings back a body that is not deprecated, and the method will go'}
]

{ #category : #accessing }
GtPharoUpgradeDeprecatedRule >> risk [
	^ #deprecated
]

{ #category : #impacts }
GtPharoUpgradeDeprecatedRule >> senderImpactsOn: aRow [
	(self table isOnlyDeprecated: aRow selector) ifFalse: [ ^ #() ].
	^ self
		impactsOn: aRow
		rule: #sendOfDeprecated
		relatedTo: ((self table gtSendersOf: aRow selector)
				reject: [ :each | each = aRow key ])
		reason: 'GT code sends ' , aRow selector
				, ', which only deprecated methods implement in the new base'
]
