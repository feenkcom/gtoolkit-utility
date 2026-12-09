"
Lost addition: Pharo added a method or class to a package GT replaces with a fork, and the fork does not have it, so loading the fork drops it.
"
Class {
	#name : #GtPharoUpgradeLostAdditionRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeLostAdditionRule >> forkLacks: aRow [
	^ (aRow recordAt: #gt)
		ifNil: [ true ]
		ifNotNil: [ :aRecord | aRecord packageName ~= (aRow stateAt: #new) packageName ]
]

{ #category : #testing }
GtPharoUpgradeLostAdditionRule >> impactsOn: aRow [
	((self isAddedToReplacedPackage: aRow) and: [ self forkLacks: aRow ])
		ifFalse: [ ^ #() ].
	^ {(self
			impactOn: aRow
			rule: #lostAddition
			reason: 'Pharo added this ' , aRow subject , ' to '
					, (self replacedPackageOf: aRow)
					, ', which GT replaces with a fork that does not have it')
			footprintKey: (self replacedPackageOf: aRow);
			yourself}
]

{ #category : #testing }
GtPharoUpgradeLostAdditionRule >> isAddedToReplacedPackage: aRow [
	"Added there, or moved there from a package GT does not replace"

	((aRow hasRealChangeOfKind: #added) and: [ self isInReplacedPackage: aRow ])
		ifTrue: [ ^ true ].
	^ aRow change notNil
		and: [ aRow change kind = #modified
				and: [ (self table origin isReplacedPackage: (aRow stateAt: #new) packageName)
						and: [ (self table origin isReplacedPackage: (aRow stateAt: #old) packageName) not ] ] ]
]

{ #category : #accessing }
GtPharoUpgradeLostAdditionRule >> risk [
	^ #lostAddition
]
