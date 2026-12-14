Class {
	#name : #BaselineOfGToolkitStackOverflowUtility,
	#superclass : #BaselineOf,
	#classVars : [
		'PostLoaded'
	],
	#category : #BaselineOfGToolkitStackOverflowUtility
}

{ #category : #baseline }
BaselineOfGToolkitStackOverflowUtility >> baseline: spec [
	<baseline>
	spec for: #'common' do: [
		spec
			baseline: 'Futures' with: [
				spec repository: 'github://feenkcom/pharo-futures:v0.6.175/src' ].

		spec package: 'GToolkit-Utility-StackOverflow' with: [
			spec requires: #(#Futures) ].
	]
]
