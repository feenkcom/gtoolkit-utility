"
Shadowing: Pharo added a method that GT already defines (#replacedAddition), that GT code on a subclass now overrides, a GT class or a GT extension on a Pharo subclass (#newOverride), or that hides a GT extension of a superclass (#shadowedExtension). Lookups use the hierarchy after the upgrade. A new override that only follows a moved method (Inherited now) or a renamed class (Renamed) is left to those rules.
"
Class {
	#name : #GtPharoUpgradeShadowingRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeShadowingRule >> impactsOn: aRow [
	(aRow isMethod and: [ aRow hasRealChangeOfKind: #added ]) ifFalse: [ ^ #() ].
	(self isInReplacedPackage: aRow) ifTrue: [ ^ #() ].
	^ (self replacedAdditionImpactsOn: aRow) , (self newOverrideImpactsOn: aRow)
		, (self shadowedExtensionImpactsOn: aRow)
]

{ #category : #testing }
GtPharoUpgradeShadowingRule >> newOverrideImpactsOn: aRow [
	"A GT patch of a method Pharo moved up to this one, or a GT override of it, is Inherited now; GT code that reaches this method through a renamed class is Renamed"

	^ self
		impactsOn: aRow
		rule: #newOverride
		relatedTo: ((self table gtOverridersOf: aRow after: #new)
				reject: [ :each | 
					(self table isMovedUp: each key)
						or: [ (self table overrodeMovedMethod: each)
								or: [ self table follows: each renameTo: aRow className ] ] ]
				thenCollect: [ :each | each key ])
		reason: 'Pharo added a method that GT code on a subclass now overrides'
]

{ #category : #testing }
GtPharoUpgradeShadowingRule >> replacedAdditionImpactsOn: aRow [
	((aRow isPresentIn: #gt) and: [ (aRow is: #gt sameAs: #new) not ])
		ifFalse: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: #replacedAddition
			reason: 'Pharo added a method GT already defines: GT''s version replaces it'}
]

{ #category : #accessing }
GtPharoUpgradeShadowingRule >> risk [
	^ #shadowing
]

{ #category : #testing }
GtPharoUpgradeShadowingRule >> shadowedExtensionImpactsOn: aRow [
	| hidden |
	(aRow isPresentIn: #gt) ifTrue: [ ^ #() ].
	(self table isRenamedCopy: aRow) ifTrue: [ ^ #() ].
	hidden := self table
			firstDefinerOf: aRow selector
			above: aRow className
			isMeta: aRow isMeta
			after: #new.
	(hidden notNil and: [ self table isGtChanged: hidden key ]) ifFalse: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: #shadowedExtension
			related: hidden key
			reason: 'Pharo added a method on a subclass: it hides the GT method '
					, hidden key}
]
