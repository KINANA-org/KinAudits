






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Industry_ActivateDeactivate]
@industryId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE industries SET industries.isActive = @isActive where industryId = @industryId  
END

GO

