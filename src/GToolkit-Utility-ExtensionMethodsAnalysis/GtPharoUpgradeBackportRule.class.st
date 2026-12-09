"
Backport: Pharo changed a key and GT already has the new Pharo version (it differs from the old base). The GT patch can go after the upgrade.
"
Class {
	#name : #GtPharoUpgradeBackportRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #rules }
GtPharoUpgradeBackportRule >> impactsOn: aRow [
	(aRow hasRealChange and: [ aRow entries notEmpty ]) ifFalse: [ ^ #() ].
	((aRow is: #gt sameAs: #new) and: [ (aRow is: #gt sameAs: #old) not ])
		ifFalse: [ ^ #() ].
	^ {self
			impactOn: aRow
			rule: #backport
			reason: ((self isInReplacedPackage: aRow)
					ifTrue: [ 'The fork already has the new Pharo version: nothing to merge' ]
					ifFalse: [ 'GT already has the new Pharo version: the GT patch can go after the upgrade' ])}
]

{ #category : #accessing }
GtPharoUpgradeBackportRule >> risk [
	^ #backport
]
