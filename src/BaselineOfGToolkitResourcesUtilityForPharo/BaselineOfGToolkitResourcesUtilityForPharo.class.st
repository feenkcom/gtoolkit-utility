Class {
	#name : #BaselineOfGToolkitResourcesUtilityForPharo,
	#superclass : #BaselineOf,
	#category : #BaselineOfGToolkitResourcesUtilityForPharo
}

{ #category : #baseline }
BaselineOfGToolkitResourcesUtilityForPharo >> baseline: spec [
	<baseline>
	spec
		for: #common
		do: [ spec
				baseline: 'GToolkitResourcesUtility'
				with: [ spec repository: 'github://feenkcom/gtoolkit-utility:main/src' ].
			spec
				package: 'GToolkit-Utility-Resources-Pharo'
				with: [ spec requires: #('GToolkitResourcesUtility') ] ]
]
