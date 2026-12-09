"
Lost change: Pharo changed a method or class in a package GT replaces with a fork, and the fork does not have the new version. #keptOld: the fork has the old Pharo version, take the new one. #diverged: the fork differs from both, merge.
"
Class {
	#name : #GtPharoUpgradeLostChangeRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeLostChangeRule >> impactsOn: aRow [
	| keptOld |
	(aRow hasRealChange and: [ self isInReplacedPackage: aRow ]) ifFalse: [ ^ #() ].
	((aRow is: #gt sameAs: #new) or: [ self isAdditionMissingInFork: aRow ])
		ifTrue: [ ^ #() ].
	keptOld := aRow is: #gt sameAs: #old.
	^ {(self
			impactOn: aRow
			rule: (keptOld ifTrue: [ #keptOld ] ifFalse: [ #diverged ])
			reason: 'Pharo ' , aRow change kind , ' this in '
					, (self replacedPackageOf: aRow) , ', which GT replaces with a fork that '
					, (keptOld
							ifTrue: [ 'kept the old Pharo version: take the new version' ]
							ifFalse: [ 'diverged from Pharo: merge' ]))
			footprintKey: (aRow entries ifEmpty: [ self replacedPackageOf: aRow ] ifNotEmpty: [ aRow key ]);
			yourself}
]

{ #category : #testing }
GtPharoUpgradeLostChangeRule >> isAdditionMissingInFork: aRow [
	"That is a Lost addition"

	^ (aRow hasRealChangeOfKind: #added) and: [ (aRow isPresentIn: #gt) not ]
]

{ #category : #accessing }
GtPharoUpgradeLostChangeRule >> risk [
	^ #lostChange
]
