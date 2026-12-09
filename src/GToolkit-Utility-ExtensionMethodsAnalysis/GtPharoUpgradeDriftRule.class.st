"
Drift: Pharo changed a method that GT code overrides (also through traits and on the class side) or calls with super.
"
Class {
	#name : #GtPharoUpgradeDriftRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeDriftRule >> impactsOn: aRow [
	| overriders superSenders |
	(aRow isMethod and: [ aRow hasRealChangeOfKind: #modified ]) ifFalse: [ ^ #() ].
	(self isInReplacedPackage: aRow) ifTrue: [ ^ #() ].
	overriders := (self table gtOverridersOf: aRow after: #new)
			collect: [ :each | each key ].
	superSenders := ((self table gtSuperSendersOf: aRow after: #new)
			collect: [ :each | each key ]) reject: [ :each | overriders includes: each ].
	^ (self
		impactsOn: aRow
		rule: #overrideOfModified
		relatedTo: overriders
		reason: 'Pharo changed a method GT code overrides: check that the override still fits')
		, (self
				impactsOn: aRow
				rule: #superSendToModified
				relatedTo: superSenders
				reason: 'Pharo changed a method GT code calls with super')
]

{ #category : #accessing }
GtPharoUpgradeDriftRule >> risk [
	^ #drift
]
