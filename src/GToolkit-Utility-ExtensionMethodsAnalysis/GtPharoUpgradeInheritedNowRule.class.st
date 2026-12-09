"
Inherited now: Pharo removed a method from a class but the class still inherits one, through its superclasses, traits or the metaclass chain. A GT patch of the method, or a GT override of it, now overrides the inherited implementation.
- A real move, when the inherited method is new at its key: #patchOfMovedMethod, #overrideOfMovedMethod (e.g. ClassDescription>>#compileSilently:classified:notifying:, now in Behavior in Pharo 14).
- Otherwise Pharo deleted an override and the class inherits a method that was already there: #patchNowInherits (GT's patch brings the deleted override back), #overrideNowInherits (e.g. AbstractWorldRenderer>>#initialize now inherits ProtoObject>>#initialize).
Both fail the check: what GT's code overrides changes.
"
Class {
	#name : #GtPharoUpgradeInheritedNowRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeInheritedNowRule >> impactsOn: aRow [
	"A real move when the inherited method is new at its key (#patchOfMovedMethod, #overrideOfMovedMethod); otherwise Pharo deleted an override and the class now inherits a method that was already there (#patchNowInherits, #overrideNowInherits). Both change what GT's code overrides"

	| inherited isMove |
	(aRow isMethod and: [ aRow hasRealChangeOfKind: #removed ]) ifFalse: [ ^ #() ].
	(self isInReplacedPackage: aRow) ifTrue: [ ^ #() ].
	inherited := (aRow stateAt: #new) inheritedFrom.
	inherited ifNil: [ ^ #() ].
	isMove := ((self table snapshotAt: #old) methodAt: inherited key) isNil.
	^ (self
		patchImpactsOn: aRow
		inherited: inherited
		isMove: isMove)
		, (self
				overrideImpactsOn: aRow
				inherited: inherited
				isMove: isMove)
]

{ #category : #impacts }
GtPharoUpgradeInheritedNowRule >> overrideImpactsOn: aRow inherited: aMethodRecord isMove: aBoolean [
	^ self
		impactsOn: aRow
		rule: (aBoolean
				ifTrue: [ #overrideOfMovedMethod ]
				ifFalse: [ #overrideNowInherits ])
		relatedTo: ((self table gtOverridersOf: aRow after: #old)
				collect: [ :each | each key ])
		reason: (aBoolean
				ifTrue: [ 'Pharo moved the method GT code overrides up to ' , aMethodRecord key
						, ': the GT override now overrides that one' ]
				ifFalse: [ 'Pharo deleted the method GT code overrides; the class now inherits '
						, aMethodRecord key , ', which the GT override now overrides' ])
]

{ #category : #impacts }
GtPharoUpgradeInheritedNowRule >> patchImpactsOn: aRow inherited: aMethodRecord isMove: aBoolean [
	(aRow entryOfKind: #(#replacement #inPlaceModification)) ifNil: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: (aBoolean
					ifTrue: [ #patchOfMovedMethod ]
					ifFalse: [ #patchNowInherits ])
			reason: (aBoolean
					ifTrue: [ 'Pharo moved this method up to ' , aMethodRecord key
							, ': GT''s patch now overrides it' ]
					ifFalse: [ 'Pharo deleted this method; the class now inherits '
							, aMethodRecord key
							, ', and GT''s patch brings the deleted override back' ])}
]

{ #category : #accessing }
GtPharoUpgradeInheritedNowRule >> risk [
	^ #inheritedNow
]
