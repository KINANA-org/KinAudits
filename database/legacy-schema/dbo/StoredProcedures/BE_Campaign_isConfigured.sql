






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Campaign_isConfigured]
@campaignId bigint,
@isConfigured bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE campaigns SET campaigns.isConfigured = @isConfigured where campaigns.campaignId = @campaignId  
END

GO

