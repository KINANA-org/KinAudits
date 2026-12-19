







CREATE PROCEDURE [dbo].[BE_Deal_Update]
(
	@dealName nvarchar(50),
	@dealNameEN varchar(50),
	@customerId BigInt,
	@accessVisitLog bit,
	@monitorProgress bit,
	@autoReporting bit,
	@isPublished bit,
	@publishNotes nvarchar(max),
	@isActive bit,
	@remarks nvarchar(255),
	@originalDealId bigInt
)
AS
	SET NOCOUNT OFF;

		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(D.dealId) from deals as D
	WHERE D.dealName = @dealName
	and D.dealId != @originalDealId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	(  SELECT COUNT(D.dealId) from deals as D
	WHERE  D.dealNameEN = @dealNameEN
	and D.dealId != @originalDealId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

Update deals
SET 
[dealName]= @dealName,
[dealNameEN] = @dealNameEN,
[customerId]= @customerId,
[accessVisitLog] = @accessVisitLog,
[monitorProgress]= @monitorProgress,
[isPublished] = @isPublished,
[publishNotes]= @publishNotes,
[autoReporting]=@autoReporting,
[isActive] = @isActive,
[remarks] = @remarks
where [dealId] = @originalDealId
SELECT [dealName], [dealNameEN],[customerId],[accessVisitLog],[monitorProgress],[isPublished],[publishNotes], [isActive],ISNULL([remarks],'')'remarks' FROM deals WHERE (dealId = @originalDealId)

GO

