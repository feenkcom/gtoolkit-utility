"
I am a rule that exists only to show the extension point in GtPharoUpgradeImpactExamples>>#aRuleCanBeAdded: I flag every method Pharo removed.
"
Class {
	#name : #GtPharoUpgradeExampleRemovalRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-Examples'
}

{ #category : #testing }
GtPharoUpgradeExampleRemovalRule >> impactsOn: aRow [
	(aRow isMethod and: [ aRow hasRealChangeOfKind: #removed ]) ifFalse: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: #removal
			reason: 'Pharo removed this method'}
]

{ #category : #accessing }
GtPharoUpgradeExampleRemovalRule >> risk [
	^ #drift
]
