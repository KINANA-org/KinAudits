






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Segment_ActivateDeactivate]
@segemntId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE segments SET segments.isActive = @isActive where segmentId = @segemntId  
END

GO

